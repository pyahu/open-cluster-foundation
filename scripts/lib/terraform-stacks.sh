#!/usr/bin/env bash

set -Eeuo pipefail

terraform_stack_directories() {
  local root="$1"
  local versions_file
  local directory

  for versions_file in "${root}"/terraform/modules/*/versions.tf; do
    [[ -f "$versions_file" ]] || continue
    directory="${versions_file%/versions.tf}"
    printf '%s\n' "${directory#"${root}"/}"
  done

  for versions_file in "${root}"/terraform/*/*/versions.tf; do
    [[ -f "$versions_file" ]] || continue
    directory="${versions_file%/versions.tf}"
    [[ "$directory" == "${root}/terraform/modules/"* ]] && continue
    printf '%s\n' "${directory#"${root}"/}"
  done
}

terraform_instance_templates() {
  local root="$1"
  local template_main
  local directory

  for template_main in "${root}"/templates/*-foundation-instance/main.tf; do
    [[ -f "$template_main" ]] || continue
    directory="${template_main%/main.tf}"
    printf '%s\n' "${directory#"${root}"/}"
  done
}

terraform_template_module() {
  local template_directory="$1"
  local module_name

  module_name="$(sed -nE 's|^[[:space:]]*source[[:space:]]*=[[:space:]]*"\.\./\.\./\.\./\.\./terraform/modules/([a-z0-9-]+)"[[:space:]]*$|\1|p' "${template_directory}/main.tf" | head -n 1)"
  [[ -n "$module_name" ]] || die "${template_directory} must use a module from terraform/modules through ../../../../terraform/modules/<name>"
  printf '%s\n' "$module_name"
}

prepare_instance_template() {
  local root="$1"
  local template="$2"
  local work_root="$3"
  local module_name
  local instance_directory

  module_name="$(terraform_template_module "${root}/${template}")"
  instance_directory="${work_root}/.local/instances/${template##*/}/terraform"
  mkdir -p "$instance_directory" "${work_root}/terraform/modules"
  cp -R "${root}/${template}/." "$instance_directory/"
  [[ -d "${work_root}/terraform/modules/${module_name}" ]] || cp -R "${root}/terraform/modules/${module_name}" "${work_root}/terraform/modules/"
  printf '%s\n' "$instance_directory"
}
