---
title: CLI and toolchain
description: Understand the Pyahu K8s mise tasks and their safety boundaries.
---

Pyahu K8s uses `mise` to pin tool versions and name common workflows. Terraform, Helmfile and kubectl remain visible underneath.

```sh
mise tasks
```

## Workstation

| Command | Purpose |
| --- | --- |
| `mise run doctor` | Check required tools and report optional helpers. |

## Kubernetes base

| Command | Purpose |
| --- | --- |
| `mise run k8s:base:check` | Detect state and check the current context. |
| `mise run k8s:base:render` | Render the selected Helmfile environment. |
| `mise run k8s:base:apply -- --yes` | Apply the selected environment. |

## Profiles

New clusters select `starter` by default. Use an explicit environment when a cluster needs a different service set.

```sh
mise run k8s:base:render -- --environment production
mise run k8s:base:apply -- --environment production --mode fresh --yes
```

Available environments are `starter`, `production`, `production-ha`, `production-data`, `default` and `all-components`. The `default` environment remains for older Pyahu K8s installations.

## OCI state

| Command | Purpose |
| --- | --- |
| `mise run oci:state:plan` | Validate and plan the remote state bucket. |
| `mise run oci:state:apply -- --yes` | Apply the bucket and write the foundation backend. |
| `mise run oci:state:backend` | Recreate the backend file from Terraform output. |

## OKE foundation

| Command | Purpose |
| --- | --- |
| `mise run oci:cluster:plan` | Validate and plan the OKE foundation. |
| `mise run oci:cluster:apply -- --yes` | Generate and apply a new foundation plan. |
| `mise run oci:kubeconfig` | Generate a dedicated kubeconfig from Terraform output. |

## Validation

| Command | Purpose |
| --- | --- |
| `mise run ci:docs` | Check generated references, writing rules and links. |
| `mise run ci:terraform` | Validate, lint and test every Terraform stack. |
| `mise run ci:kubernetes` | Render profiles and validate resource schemas. |
| `mise run ci:e2e` | Install the base on a disposable Kind cluster. |

:::caution[Before apply]
Verify the kubeconfig and current context. For OCI provisioning also check the OCI profile and Terraform plan. `--yes` removes the prompt, not the responsibility to review.
:::

The [full CLI reference](https://github.com/pyahu/open-cluster-foundation/blob/main/docs/cli.md) covers private instance workflows and links to the migration controls.
