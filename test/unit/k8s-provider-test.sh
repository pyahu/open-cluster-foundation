#!/usr/bin/env bash

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib/common.sh
source "${SCRIPT_DIR}/../../scripts/lib/common.sh"
# shellcheck source=scripts/lib/k8s-provider.sh
source "${SCRIPT_DIR}/../../scripts/lib/k8s-provider.sh"

expect_failure() {
  local description="$1"
  shift

  if ("$@") >/dev/null 2>&1; then
    printf 'expected failure: %s\n' "$description" >&2
    exit 1
  fi
}

azure_nodes="azure:///subscriptions/00000000-0000-0000-0000-000000000003/resourceGroups/example-prod-nodes/providers/Microsoft.Compute/virtualMachineScaleSets/aks-system-12345678-vmss/virtualMachines/0
azure:///subscriptions/00000000-0000-0000-0000-000000000003/resourceGroups/example-prod-nodes/providers/Microsoft.Compute/virtualMachineScaleSets/aks-system-12345678-vmss/virtualMachines/1"
oci_nodes="ocid1.instance.oc1.eu-frankfurt-1.example
oci://ocid1.instance.oc1.eu-frankfurt-1.other"
kind_nodes="kind://docker/ocf-e2e/ocf-e2e-worker
kind://docker/ocf-e2e/ocf-e2e-worker2"

[[ "$(cluster_provider_from_ids "$azure_nodes")" == "azure" ]]
[[ "$(cluster_provider_from_ids "$oci_nodes")" == "oci" ]]
[[ "$(cluster_provider_from_ids "$kind_nodes")" == "generic" ]]
[[ "$(cluster_provider_from_ids "")" == "generic" ]]
expect_failure "mixed providers" cluster_provider_from_ids "${azure_nodes}
${oci_nodes}"

[[ "$(resolve_cluster_provider auto azure)" == "azure" ]]
[[ "$(resolve_cluster_provider auto generic)" == "generic" ]]
[[ "$(resolve_cluster_provider azure azure)" == "azure" ]]
[[ "$(resolve_cluster_provider azure generic)" == "azure" ]]
[[ "$(resolve_cluster_provider oci generic)" == "oci" ]]
expect_failure "an OCI request on AKS nodes" resolve_cluster_provider oci azure
expect_failure "a generic request on AKS nodes" resolve_cluster_provider generic azure
expect_failure "an unknown provider" resolve_cluster_provider gcp generic

printf 'Kubernetes cluster provider unit tests passed\n'
