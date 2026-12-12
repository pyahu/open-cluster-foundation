#!/usr/bin/env bash

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib/common.sh
source "${SCRIPT_DIR}/../../scripts/lib/common.sh"
# shellcheck source=scripts/lib/azure.sh
source "${SCRIPT_DIR}/../../scripts/lib/azure.sh"

TEST_ROOT="$(mktemp -d)"
trap 'rm -rf "${TEST_ROOT}"' EXIT

VALID_OUTPUT='{"cluster_id":"/subscriptions/00000000-0000-0000-0000-000000000003/resourceGroups/example-prod/providers/Microsoft.ContainerService/managedClusters/example-prod","cluster_name":"example-prod","endpoint":"PUBLIC_ENDPOINT","region":"centralindia","resource_group_name":"example-prod","subscription_id":"00000000-0000-0000-0000-000000000003"}'
TERRAFORM_OUTPUT="$VALID_OUTPUT"
CALLS="${TEST_ROOT}/calls"
export OCF_KUBECONFIG_PATH="${TEST_ROOT}/generated/kubeconfig.yaml"

terraform() {
  [[ "$*" == *"output -json kubeconfig"* ]] || return 1
  printf '%s\n' "$TERRAFORM_OUTPUT"
}

az() {
  printf 'az %s\n' "$*" >>"$CALLS"
}

kubelogin() {
  printf 'kubelogin %s\n' "$*" >>"$CALLS"
}

generated_path="$(generate_azure_kubeconfig "${TEST_ROOT}/terraform" 2>/dev/null)"
[[ "$generated_path" == "$OCF_KUBECONFIG_PATH" ]]
[[ -d "${TEST_ROOT}/generated" ]]
expected_calls="az aks get-credentials --subscription 00000000-0000-0000-0000-000000000003 --resource-group example-prod --name example-prod --file ${OCF_KUBECONFIG_PATH} --overwrite-existing --only-show-errors
kubelogin convert-kubeconfig --login azurecli --kubeconfig ${OCF_KUBECONFIG_PATH}"
[[ "$(<"$CALLS")" == "$expected_calls" ]]

expect_rejection() {
  local description="$1"
  local output="$2"

  : >"$CALLS"
  TERRAFORM_OUTPUT="$output"
  if (generate_azure_kubeconfig "${TEST_ROOT}/terraform") >/dev/null 2>&1; then
    printf 'expected rejection: %s\n' "$description" >&2
    exit 1
  fi
  [[ ! -s "$CALLS" ]] || {
    printf 'Azure CLI ran despite %s\n' "$description" >&2
    exit 1
  }
}

expect_rejection "an unsafe cluster name" "$(jq -c '.cluster_name = "example; touch /tmp/unsafe"' <<<"$VALID_OUTPUT")"
expect_rejection "an invalid subscription" "$(jq -c '.subscription_id = "not-a-subscription"' <<<"$VALID_OUTPUT")"
expect_rejection "a private endpoint" "$(jq -c '.endpoint = "PRIVATE_ENDPOINT"' <<<"$VALID_OUTPUT")"
expect_rejection "a missing resource group" "$(jq -c 'del(.resource_group_name)' <<<"$VALID_OUTPUT")"
expect_rejection "an unsafe resource group" "$(jq -c '.resource_group_name = "rg;id"' <<<"$VALID_OUTPUT")"

printf 'Azure unit tests passed\n'
