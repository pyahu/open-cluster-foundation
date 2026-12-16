# Pyahu K8s

<img src="website/public/assets/mark.svg" alt="Pyahu" width="48" height="48" />

[![CI](https://github.com/pyahu/open-cluster-foundation/actions/workflows/ci.yaml/badge.svg)](https://github.com/pyahu/open-cluster-foundation/actions/workflows/ci.yaml)
[![Release](https://img.shields.io/github/v/release/pyahu/open-cluster-foundation?sort=semver)](https://github.com/pyahu/open-cluster-foundation/releases)
[![License](https://img.shields.io/github/license/pyahu/open-cluster-foundation)](LICENSE)
[![Kubernetes](https://img.shields.io/badge/Kubernetes-tested-326CE5?logo=kubernetes&logoColor=white)](docs/reference/compatibility.md)
[![Website](https://img.shields.io/badge/website-docs-2563EB)](https://k8s.pyahu.io)

Review the shared services behind a Kubernetes application. Pyahu K8s ships
Helmfile profiles for Envoy Gateway, TLS, Argo CD and observability. Inspect
them locally or check an existing cluster before installing anything.

## What you get

- **Traffic:** Envoy Gateway and cert-manager for routing and certificates.
- **Delivery:** Argo CD for GitOps.
- **Observability:** Prometheus, Grafana, Loki, Tempo and Alloy.
- **Optional services:** operators for databases, messaging, identity and secrets.
- **Optional provisioning:** Terraform modules for OCI networking and OKE.

| Current support | Status |
| --- | --- |
| Cloud | OCI available (OKE) |
| Kubernetes | Designed for 1.30 or newer, tested end to end on 1.36.1 |
| Azure | Experimental (AKS), not supported; see [Azure provider](docs/azure.md) |
| Other clouds | Magalu Cloud and DigitalOcean planned |
| License | MIT |

See the generated [compatibility reference](docs/reference/compatibility.md)
for the exact evidence behind these statements.

## How it fits together

Helmfile selects shared services for a profile. Your team owns application routes,
workloads and recovery policies. Keep existing provider-managed components under
their current owner. See the [architecture](https://k8s.pyahu.io/docs/architecture/)
to check each boundary.

## Start safely

Use a tested release instead of `main` for a real installation:

```sh
git clone --branch v2026.9.0 --depth 1 \
  https://github.com/pyahu/open-cluster-foundation.git
cd open-cluster-foundation
mise trust
mise install
```

Preview the starter charts without credentials or a cluster.

```sh
mise exec -- helmfile -f kubernetes/production-base/helmfile.yaml.gotmpl -e starter template > starter.yaml
```

Use the [getting started guide](https://k8s.pyahu.io/docs/) to review the output,
check an existing cluster and render the complete profile. Do not apply the
chart preview directly. For a new cluster, see [optional provisioning](docs/README.md#create-a-new-oci-cluster).

## Command surface

The project uses `mise` as the entrypoint for both the pinned toolchain and the
common workflows.

```sh
mise tasks
```

The tasks are grouped by intent:

| Intent | Tasks |
| --- | --- |
| Check the workstation | `doctor` |
| Manage remote state | `oci:state:plan`, `oci:state:apply` |
| Manage the OKE foundation | `oci:cluster:plan`, `oci:cluster:apply`, `oci:kubeconfig` |
| Manage a private instance | `oci:instance:new`, `oci:instance:plan`, `oci:instance:apply`, `oci:instance:kubeconfig` |
| Evaluate the experimental Azure provider | `azure:state:plan`, `azure:state:apply`, `azure:cluster:plan`, `azure:cluster:apply`, `azure:cluster:destroy`, `azure:kubeconfig` |
| Inspect the Kubernetes base | `k8s:base:check`, `k8s:base:render` |
| Install the Kubernetes base | `k8s:base:apply` |
| Build, run or publish the website | `site:build`, `site:dev`, `site:deploy` |
| Run project checks | `ci:docs`, `ci:site`, `ci:scripts`, `ci:terraform`, `ci:kubernetes`, `ci:supply-chain`, `ci:e2e` |

Apply tasks require `--yes` or interactive confirmation. The Kubernetes
preflight also checks whether the current cluster is fresh, managed by Pyahu K8s or a
legacy installation that needs a compatible upgrade path.

Read the [CLI guide](docs/cli.md) for flags, profiles and examples.

## Choose the right profile

| Profile | Use it for |
| --- | --- |
| `starter` | A small first installation with edge, TLS, GitOps and observability |
| `production` | The control plane plus database and messaging operators |
| `production-ha` | Failure tolerant services with durable observability |
| `production-data` | Production plus Kafka, Kafka Connect and Valkey support |
| `all-components` | Explicit evaluation of every optional component |

Profiles are installation choices, not automatic capacity decisions. Review
[capacity and cost planning](docs/capacity-planning.md) before using the high
availability or stateful profiles.

## Documentation

Start with the guide that matches your goal:

| Goal | Guide |
| --- | --- |
| Understand the project | [Documentation home](docs/README.md) |
| Learn the commands | [CLI and toolchain](docs/cli.md) |
| Run or publish the website | [Website deployment](docs/site.md) |
| Create an OCI foundation | [OCI foundation](terraform/oci/foundation/README.md) |
| Install cluster services | [Kubernetes production base](kubernetes/production-base/README.md) |
| Upgrade an existing cluster | [Compatibility and migrations](docs/compatibility.md) |
| Plan high availability | [Production HA](docs/production-ha.md) |
| Operate, recover or uninstall | [Lifecycle](docs/lifecycle.md) |
| Understand design choices | [Implementation decisions](docs/implementation-decisions.md) |
| Evaluate the experimental Azure provider | [Azure provider](docs/azure.md) |
| Add another cloud | [Provider contract](docs/provider-contract.md) |

Component versions and compatibility tables are generated from the same
machine readable sources used by the installer. Run `mise run docs:generate`
after changing those sources.

<a id="what-ocf-does-not-claim"></a>

## What Pyahu K8s does not claim

- It is not multi cloud yet. Only OCI has an implemented Terraform module;
  the Azure module is experimental.
- A passing test suite does not replace a review of security, cost, recovery
  objectives or local compliance requirements.
- Example stateful resources need sizing, credentials and retention policies
  chosen for the workload.
- The standalone Terraform Registry module is not published. Pin a project
  release through the Git source until the provider contract says otherwise.

These limits are intentional and visible so teams can decide whether Pyahu K8s fits
their environment.

## Contributing

Contributions should keep the command surface small, preserve safe defaults and
include evidence appropriate to the change. Read [CONTRIBUTING.md](CONTRIBUTING.md)
before opening a pull request.

Pyahu K8s is maintained by [Pyahu](https://github.com/pyahu) and
released under the [MIT License](LICENSE).
