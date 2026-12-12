#!/usr/bin/env bash

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"
source "${SCRIPT_DIR}/lib/terraform-stacks.sh"

require_command terraform
require_command tflint
require_command yq

TERRAFORM_DIRS=()
while IFS= read -r dir; do
  TERRAFORM_DIRS+=("$dir")
done < <(terraform_stack_directories "$OCF_ROOT")
[[ "${#TERRAFORM_DIRS[@]}" -gt 0 ]] || die "no Terraform stacks found under terraform/"

TEMPLATE_DIRS=()
while IFS= read -r template; do
  TEMPLATE_DIRS+=("$template")
done < <(terraform_instance_templates "$OCF_ROOT")

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

log "checking Terraform formatting"
terraform fmt -check -recursive "${OCF_ROOT}/terraform" "${OCF_ROOT}/templates"

for dir in "${TERRAFORM_DIRS[@]}"; do
  log "validating ${dir}"
  terraform -chdir="${OCF_ROOT}/${dir}" init -backend=false -input=false >/dev/null
  terraform -chdir="${OCF_ROOT}/${dir}" validate
done

for dir in "${TERRAFORM_DIRS[@]}"; do
  [[ -d "${OCF_ROOT}/${dir}/tests" ]] || continue
  log "testing ${dir}"
  terraform -chdir="${OCF_ROOT}/${dir}" test
done

TEMPLATE_WORK_DIRS=()
for template in "${TEMPLATE_DIRS[@]+"${TEMPLATE_DIRS[@]}"}"; do
  log "validating ${template}"
  template_work_dir="$(prepare_instance_template "$OCF_ROOT" "$template" "$WORK_DIR")"
  terraform -chdir="$template_work_dir" init -backend=false -input=false >/dev/null
  terraform -chdir="$template_work_dir" validate
  TEMPLATE_WORK_DIRS+=("${template}:${template_work_dir}")
done

for dir in "${TERRAFORM_DIRS[@]}"; do
  log "linting ${dir}"
  tflint --chdir="${OCF_ROOT}/${dir}" --config="${OCF_ROOT}/.tflint.hcl"
done

for entry in "${TEMPLATE_WORK_DIRS[@]+"${TEMPLATE_WORK_DIRS[@]}"}"; do
  log "linting ${entry%%:*}"
  tflint --chdir="${entry#*:}" --config="${OCF_ROOT}/.tflint.hcl"
done

log "validating provider contract and standalone module packages"
"${SCRIPT_DIR}/ci-provider-contract.sh"

log "terraform checks passed"
