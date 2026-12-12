#!/usr/bin/env bash

set -Eeuo pipefail

AZURE_UUID_PATTERN='^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'

generate_azure_kubeconfig() {
  local terraform_dir="$1"
  local kubeconfig_json
  local cluster_name
  local resource_group
  local subscription_id
  local endpoint
  local kubeconfig_path

  require_command az
  require_command jq
  require_command kubelogin
  require_command terraform

  kubeconfig_json="$(terraform -chdir="$terraform_dir" output -json kubeconfig)" || die "Terraform has no kubeconfig output; apply the Azure foundation first"
  cluster_name="$(jq -er '.cluster_name' <<<"$kubeconfig_json")" || die "kubeconfig output is missing cluster_name"
  resource_group="$(jq -er '.resource_group_name' <<<"$kubeconfig_json")" || die "kubeconfig output is missing resource_group_name"
  subscription_id="$(jq -er '.subscription_id' <<<"$kubeconfig_json")" || die "kubeconfig output is missing subscription_id"
  endpoint="$(jq -er '.endpoint' <<<"$kubeconfig_json")" || die "kubeconfig output is missing endpoint"

  [[ "$cluster_name" =~ ^[a-z][a-z0-9-]{2,40}$ ]] || die "Terraform returned an invalid cluster name"
  [[ "$resource_group" =~ ^[-A-Za-z0-9._()]{1,89}[-A-Za-z0-9_()]$ ]] || die "Terraform returned an invalid resource group name"
  [[ "$subscription_id" =~ $AZURE_UUID_PATTERN ]] || die "Terraform returned an invalid subscription ID"
  [[ "$endpoint" == "PUBLIC_ENDPOINT" ]] || die "only the public AKS API endpoint is implemented; got ${endpoint}"

  kubeconfig_path="${OCF_KUBECONFIG_PATH:-${HOME:?}/.kube/${cluster_name}.yaml}"
  [[ "$kubeconfig_path" == /* ]] || die "kubeconfig path must be absolute"
  umask 077
  mkdir -p "$(dirname "$kubeconfig_path")"

  log "writing kubeconfig to ${kubeconfig_path}" >&2
  az aks get-credentials \
    --subscription "$subscription_id" \
    --resource-group "$resource_group" \
    --name "$cluster_name" \
    --file "$kubeconfig_path" \
    --overwrite-existing \
    --only-show-errors >&2
  kubelogin convert-kubeconfig --login azurecli --kubeconfig "$kubeconfig_path" >&2
  printf '%s\n' "$kubeconfig_path"
}
