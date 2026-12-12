#!/usr/bin/env bash

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib/common.sh
source "${SCRIPT_DIR}/../../scripts/lib/common.sh"
# shellcheck source=scripts/lib/terraform-stacks.sh
source "${SCRIPT_DIR}/../../scripts/lib/terraform-stacks.sh"

TEST_ROOT="$(mktemp -d)"
trap 'rm -rf "${TEST_ROOT}"' EXIT

FIXTURE="${TEST_ROOT}/repository"
for directory in \
  terraform/modules/alpha-foundation \
  terraform/modules/beta-foundation \
  terraform/alpha/bootstrap-state \
  terraform/alpha/foundation \
  terraform/beta/foundation \
  terraform/modules/alpha-foundation/examples/basic \
  templates/alpha-foundation-instance; do
  mkdir -p "${FIXTURE}/${directory}"
done
for stack in \
  terraform/modules/alpha-foundation \
  terraform/modules/beta-foundation \
  terraform/alpha/bootstrap-state \
  terraform/alpha/foundation \
  terraform/beta/foundation; do
  : >"${FIXTURE}/${stack}/versions.tf"
done
: >"${FIXTURE}/terraform/modules/alpha-foundation/examples/basic/main.tf"
mkdir -p "${FIXTURE}/terraform/notes"
printf 'module "foundation" {\n  source = "../../../../terraform/modules/alpha-foundation"\n}\n' >"${FIXTURE}/templates/alpha-foundation-instance/main.tf"

expected_stacks="$(printf '%s\n' \
  terraform/modules/alpha-foundation \
  terraform/modules/beta-foundation \
  terraform/alpha/bootstrap-state \
  terraform/alpha/foundation \
  terraform/beta/foundation)"
[[ "$(terraform_stack_directories "$FIXTURE")" == "$expected_stacks" ]]

[[ "$(terraform_instance_templates "$FIXTURE")" == "templates/alpha-foundation-instance" ]]
[[ "$(terraform_template_module "${FIXTURE}/templates/alpha-foundation-instance")" == "alpha-foundation" ]]

work_root="${TEST_ROOT}/work"
instance_directory="$(prepare_instance_template "$FIXTURE" templates/alpha-foundation-instance "$work_root")"
[[ "$instance_directory" == "${work_root}/.local/instances/alpha-foundation-instance/terraform" ]]
[[ -f "${instance_directory}/main.tf" ]]
[[ -f "${work_root}/terraform/modules/alpha-foundation/versions.tf" ]]

mkdir -p "${FIXTURE}/templates/broken-foundation-instance"
printf 'module "foundation" {\n  source = "github.com/example/module"\n}\n' >"${FIXTURE}/templates/broken-foundation-instance/main.tf"
if (terraform_template_module "${FIXTURE}/templates/broken-foundation-instance") >/dev/null 2>&1; then
  printf 'a template outside terraform/modules must be rejected\n' >&2
  exit 1
fi

printf 'Terraform stack discovery unit tests passed\n'
