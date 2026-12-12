#!/usr/bin/env bash

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"
source "${SCRIPT_DIR}/lib/azure.sh"

ACTION="${1:-plan}"
shift || true

AUTO_APPROVE="${OCF_AUTO_APPROVE:-false}"

usage() {
  cat <<'EOF'
Usage:
  scripts/azure-foundation.sh plan
  scripts/azure-foundation.sh apply [--yes]
  scripts/azure-foundation.sh kubeconfig
  scripts/azure-foundation.sh destroy [--yes]

destroy plans the removal of every resource in the foundation state, shows
the plan and asks for confirmation before applying it. The remote state
account from bootstrap-state is not part of this state and is kept.

Environment:
  OCF_AUTO_APPROVE=true    Skip interactive confirmation for apply and destroy.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --yes)
      AUTO_APPROVE="true"
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      die "unknown argument: $1"
      ;;
  esac
  shift
done

FOUNDATION_DIR="${OCF_ROOT}/terraform/azure/foundation"
PLAN_FILE="${FOUNDATION_DIR}/.terraform/ocf-azure-foundation.tfplan"
DESTROY_PLAN_FILE="${FOUNDATION_DIR}/.terraform/ocf-azure-foundation-destroy.tfplan"

prepare() {
  require_command terraform
  require_file "${FOUNDATION_DIR}/backend.hcl" "Run mise run azure:state:apply first, or create backend.hcl from the bootstrap-state output."
  require_file "${FOUNDATION_DIR}/terraform.tfvars" "Copy terraform.tfvars.example and fill the cluster inputs first."

  log "initializing Terraform in ${FOUNDATION_DIR}"
  terraform -chdir="$FOUNDATION_DIR" init -backend-config=backend.hcl

  log "checking Terraform formatting"
  terraform -chdir="$FOUNDATION_DIR" fmt -check -recursive

  log "validating Terraform configuration"
  terraform -chdir="$FOUNDATION_DIR" validate
}

run_plan() {
  prepare
  log "planning Azure Kubernetes foundation"
  terraform -chdir="$FOUNDATION_DIR" plan -out="$PLAN_FILE"
}

run_destroy_plan() {
  prepare
  log "planning the destruction of the Azure Kubernetes foundation"
  terraform -chdir="$FOUNDATION_DIR" plan -destroy -out="$DESTROY_PLAN_FILE"
}

case "$ACTION" in
  plan)
    run_plan
    log "plan saved to ${PLAN_FILE}"
    ;;
  apply)
    run_plan
    confirm_apply "This will create or update Azure networking, identities, AKS and node pool resources" "$AUTO_APPROVE"
    terraform -chdir="$FOUNDATION_DIR" apply "$PLAN_FILE"
    terraform -chdir="$FOUNDATION_DIR" output kubeconfig
    ;;
  kubeconfig)
    generate_azure_kubeconfig "$FOUNDATION_DIR"
    ;;
  destroy)
    run_destroy_plan
    confirm_apply "This will DESTROY the AKS cluster, its node resource group with every disk and load balancer, the network, identities, ingress IP and registry" "$AUTO_APPROVE"
    terraform -chdir="$FOUNDATION_DIR" apply "$DESTROY_PLAN_FILE"
    ;;
  -h|--help)
    usage
    ;;
  *)
    usage
    die "unknown action: ${ACTION}"
    ;;
esac
