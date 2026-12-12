#!/usr/bin/env bash

set -Eeuo pipefail

cluster_provider_from_ids() {
  local provider_ids="$1"
  local provider_id
  local provider
  local detected=""

  while IFS= read -r provider_id; do
    [[ -n "$provider_id" ]] || continue
    case "$provider_id" in
      azure://*)
        provider="azure"
        ;;
      oci://* | ocid1.instance.*)
        provider="oci"
        ;;
      *)
        provider="generic"
        ;;
    esac

    if [[ -z "$detected" ]]; then
      detected="$provider"
    elif [[ "$detected" != "$provider" ]]; then
      die "nodes of the current context report more than one cloud provider: ${detected} and ${provider}"
    fi
  done <<<"$provider_ids"

  printf '%s\n' "${detected:-generic}"
}

resolve_cluster_provider() {
  local requested="$1"
  local detected="$2"

  case "$requested" in
    auto)
      printf '%s\n' "$detected"
      ;;
    oci | azure | generic)
      if [[ "$detected" != "generic" && "$requested" != "$detected" ]]; then
        die "requested cluster provider ${requested} does not match the ${detected} nodes of the current context"
      fi
      printf '%s\n' "$requested"
      ;;
    *)
      die "unknown cluster provider: ${requested}; expected auto, oci, azure or generic"
      ;;
  esac
}

current_cluster_provider_ids() {
  kubectl get nodes -o jsonpath='{range .items[*]}{.spec.providerID}{"\n"}{end}'
}
