#!/usr/bin/env bash

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"

CONTRACT_FILE="${OCF_ROOT}/terraform/provider-contract.yaml"
PACKAGE_ROOT="$(mktemp -d)"
trap 'rm -rf "$PACKAGE_ROOT"' EXIT

require_command rg
require_command terraform
require_command yq
require_file "$CONTRACT_FILE"

CONTRACT_VERSION="$(yq -r '.metadata.version' "$CONTRACT_FILE")"
[[ "$CONTRACT_VERSION" =~ ^([0-9]+)\.([0-9]+)\.[0-9]+$ ]] || die "provider contract version must use SemVer"
CONTRACT_MAJOR="${BASH_REMATCH[1]}"
CONTRACT_MINOR="${BASH_REMATCH[2]}"
[[ "$(yq -r '[.providers[] | select(.status == "implemented")] | length' "$CONTRACT_FILE")" -gt 0 ]] || die "provider contract must contain at least one implemented provider"
[[ "$(yq -r '([.providers[].name] | length) == ([.providers[].name] | unique | length)' "$CONTRACT_FILE")" == "true" ]] || die "provider contract contains duplicate provider names"
[[ "$(yq -r '[.providers[].status] - .spec.supportLevels | length' "$CONTRACT_FILE")" == "0" ]] || die "provider contract contains an unknown support status"

contract_list() {
  yq -o=json -I=0 "$1 // []" "$CONTRACT_FILE"
}

contract_compatible() {
  local module_contract_version="$1"

  [[ "$module_contract_version" =~ ^([0-9]+)\.([0-9]+)\.[0-9]+$ ]] || return 1
  [[ "${BASH_REMATCH[1]}" == "$CONTRACT_MAJOR" && "${BASH_REMATCH[2]}" -le "$CONTRACT_MINOR" ]]
}

conformance_run() {
  local provider="$1"
  local terraform_provider="$2"
  local module_contract_version="$3"
  local required_fields
  local optional_fields
  local subnet_keys
  local capability_keys
  local kubeconfig_keys
  local endpoint_values
  local registry_keys
  local node_pool_keys

  required_fields="$(contract_list '.spec.outputFields')"
  optional_fields="$(contract_list '.spec.optionalOutputFields')"
  subnet_keys="$(contract_list '.spec.outputShape.subnetIds.requiredKeys')"
  capability_keys="$(contract_list '.spec.outputShape.capabilities.requiredKeys')"
  kubeconfig_keys="$(contract_list '.spec.outputShape.kubeconfig.requiredKeys')"
  endpoint_values="$(contract_list '.spec.outputShape.kubeconfig.endpointValues')"
  registry_keys="$(contract_list '.spec.outputShape.containerRegistry.requiredKeys')"
  node_pool_keys="$(contract_list '.spec.nodePool.required')"

  cat <<EOF

run "ocf_provider_contract_conformance" {
  command = plan

  assert {
    condition     = output.provider_contract.schema_version == "${module_contract_version}"
    error_message = "provider_contract.schema_version must equal the contractVersion in module.yaml."
  }

  assert {
    condition     = output.provider_contract.provider.name == "${provider}" && output.provider_contract.provider.terraform_source == "${terraform_provider}"
    error_message = "provider_contract.provider must name ${provider} and ${terraform_provider}."
  }

  assert {
    condition     = alltrue([for field in ${required_fields} : contains(keys(output.provider_contract), field)])
    error_message = "provider_contract is missing a required field."
  }

  assert {
    condition     = alltrue([for field in keys(output.provider_contract) : contains(concat(${required_fields}, ${optional_fields}), field)])
    error_message = "provider_contract contains a field that the provider contract does not define."
  }

  assert {
    condition     = alltrue([for key in ${subnet_keys} : contains(keys(output.provider_contract.network.subnet_ids), key)])
    error_message = "provider_contract.network.subnet_ids is missing a required key."
  }

  assert {
    condition     = alltrue([for key in ${capability_keys} : contains(keys(output.provider_contract.capabilities), key)])
    error_message = "provider_contract.capabilities is missing a required key."
  }

  assert {
    condition     = alltrue([for key in ${kubeconfig_keys} : contains(keys(output.provider_contract.kubeconfig), key)]) && contains(${endpoint_values}, output.provider_contract.kubeconfig.endpoint)
    error_message = "provider_contract.kubeconfig is missing a required key or uses an unknown endpoint mode."
  }

  assert {
    condition     = alltrue([for pool in values(output.provider_contract.node_pools) : alltrue([for key in ${node_pool_keys} : contains(keys(pool), key)])])
    error_message = "A provider_contract node pool is missing a required key."
  }

  assert {
    condition     = try(output.provider_contract.container_registry, null) == null || try(alltrue([for key in ${registry_keys} : contains(keys(output.provider_contract.container_registry), key)]), false)
    error_message = "provider_contract.container_registry must be null or contain every required key."
  }
}
EOF
}

while IFS=$'\t' read -r provider status module_path module_version registry_address registry_repository; do
  module_directory="${OCF_ROOT}/${module_path}"
  module_name="${module_path##*/}"
  module_manifest="${module_directory}/module.yaml"

  require_file "${module_directory}/README.md"
  require_file "${module_directory}/variables.tf"
  require_file "${module_directory}/outputs.tf"
  require_file "${module_directory}/versions.tf"
  require_file "${module_directory}/VERSION"
  require_file "${module_directory}/CHANGELOG.md"
  require_file "${module_directory}/LICENSE"
  require_file "${module_directory}/tests/contracts.tftest.hcl"
  require_file "$module_manifest"

  diff -q -B "${OCF_ROOT}/LICENSE" "${module_directory}/LICENSE" >/dev/null || die "${module_name} license differs from the project license"
  [[ "$(<"${module_directory}/VERSION")" == "$module_version" ]] || die "${module_name} VERSION does not match provider-contract.yaml"
  [[ "$module_version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "${module_name} version must use SemVer"
  [[ "$(yq -r '.metadata.version' "$module_manifest")" == "$module_version" ]] || die "${module_name} manifest version does not match"
  [[ "$(yq -r '.spec.provider' "$module_manifest")" == "$provider" ]] || die "${module_name} manifest provider does not match"
  [[ "$(yq -r '.spec.status' "$module_manifest")" == "$status" ]] || die "${module_name} manifest status does not match provider-contract.yaml"
  module_contract_version="$(yq -r '.spec.contractVersion' "$module_manifest")"
  contract_compatible "$module_contract_version" || die "${module_name} contract version ${module_contract_version} is not compatible with contract ${CONTRACT_VERSION}"
  terraform_provider="$(yq -r '.spec.terraformProvider' "$module_manifest")"
  [[ "$terraform_provider" =~ ^[a-z0-9-]+/[a-z0-9-]+$ ]] || die "${module_name} manifest terraformProvider must use namespace/type"
  terraform_provider_type="${terraform_provider##*/}"
  [[ "$(yq -r '.spec.registry.address' "$module_manifest")" == "$registry_address" ]] || die "${module_name} registry address does not match"
  [[ "$(yq -r '.spec.registry.repository' "$module_manifest")" == "$registry_repository" ]] || die "${module_name} registry repository does not match"
  registry_publication="$(yq -r '.spec.registry.publication' "$module_manifest")"
  [[ "$registry_publication" == "dedicated-repository-required" ]] || die "${module_name} must not claim direct public Registry publication from the monorepo"
  [[ "$registry_repository" == terraform-"$terraform_provider_type"-* ]] || die "${module_name} registry repository violates the public Registry naming contract"
  [[ "$registry_address" == */"$terraform_provider_type" ]] || die "${module_name} registry address must end with its Terraform provider type"

  evidence_present="$(PROVIDER="$provider" yq -r '.providers[] | select(.name == strenv(PROVIDER)) | has("evidence")' "$CONTRACT_FILE")"
  if [[ "$status" == "implemented" || "$evidence_present" == "true" ]]; then
    evidence_mode="$(PROVIDER="$provider" yq -er '.providers[] | select(.name == strenv(PROVIDER)) | .evidence.mode' "$CONTRACT_FILE")"
    evidence_kubernetes_version="$(PROVIDER="$provider" yq -er '.providers[] | select(.name == strenv(PROVIDER)) | .evidence.kubernetesVersion' "$CONTRACT_FILE")"
    evidence_observed_at="$(PROVIDER="$provider" yq -er '.providers[] | select(.name == strenv(PROVIDER)) | .evidence.observedAt' "$CONTRACT_FILE")"
    [[ "$evidence_mode" == "read-only" || "$evidence_mode" == "integration" ]] || die "${module_name} evidence mode must be read-only or integration"
    [[ "$evidence_kubernetes_version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "${module_name} evidence Kubernetes version must use major.minor.patch"
    [[ "$evidence_observed_at" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || die "${module_name} evidence observation date must use YYYY-MM-DD"
  fi
  rg -q "^## ${module_version}$" "${module_directory}/CHANGELOG.md" || die "${module_name} changelog does not contain its current version"
  rg -q 'source[[:space:]]*=[[:space:]]*"\.\./\.\."' "${module_directory}/examples" -g '*.tf' || die "${module_name} unpublished example must use its packaged module"

  for input_name in $(yq -r '.spec.inputs.required[]' "$CONTRACT_FILE"); do
    rg -q "^variable \"${input_name}\"" "${module_directory}/variables.tf" || die "${module_name} is missing contract input ${input_name}"
  done
  semantic_input="$(PROVIDER="$provider" yq -r '.spec.inputs.semantic.network_cidr[strenv(PROVIDER)] // ""' "$CONTRACT_FILE")"
  [[ -n "$semantic_input" ]] || die "${module_name} has no network_cidr mapping in provider-contract.yaml"
  rg -q "^variable \"${semantic_input}\"" "${module_directory}/variables.tf" || die "${module_name} is missing the network_cidr input ${semantic_input}"
  rg -q '^output "provider_contract"' "${module_directory}/outputs.tf" || die "${module_name} is missing the provider_contract output"
  if rg -n 'source[[:space:]]*=[[:space:]]*"\.\./' "$module_directory" -g '*.tf' -g '!**/examples/**'; then
    die "${module_name} depends on Terraform source outside its package"
  fi

  package_directory="$("${SCRIPT_DIR}/package-terraform-module.sh" "$module_name" "$PACKAGE_ROOT")"
  cmp -s "${OCF_ROOT}/LICENSE" "${package_directory}/LICENSE" || die "${module_name} package license differs from the project license"
  [[ ! -e "${package_directory}/.terraform.lock.hcl" ]] || die "${module_name} package must not include a dependency lock file"

  terraform -chdir="$package_directory" fmt -check -recursive
  conformance_run "$provider" "$terraform_provider" "$module_contract_version" >>"${package_directory}/tests/contracts.tftest.hcl"
  terraform -chdir="$package_directory" init -backend=false -input=false >/dev/null
  terraform -chdir="$package_directory" validate >/dev/null
  if ! test_output="$(terraform -chdir="$package_directory" test 2>&1)"; then
    printf '%s\n' "$test_output" >&2
    die "${module_name} package tests or provider contract conformance failed"
  fi
  log "provider module ${provider}/${module_name} ${module_version} (${status}) satisfies contract ${module_contract_version} under contract ${CONTRACT_VERSION}"
done < <(yq -r '.providers[] | select(.status == "implemented" or .status == "experimental") | [.name, .status, .modulePath, .moduleVersion, .registryAddress, .registryRepository] | @tsv' "$CONTRACT_FILE")
