# Working in this repository

Open Cluster Foundation (OCF) provides readable building blocks for creating and operating a Kubernetes
foundation: Terraform for the cloud (OCI with OKE is the only provider implemented), Helmfile for the cluster
services and `mise` tasks as the command surface, so operators can review every change before applying it.
[CONTRIBUTING.md](CONTRIBUTING.md) has the full rules.

## Map

| Path | What |
| ---- | ---- |
| `terraform/` | `oci/bootstrap-state`, `oci/foundation`, the provider modules in `modules/` and `provider-contract.yaml` |
| `kubernetes/production-base/` | `helmfile.yaml.gotmpl`, `versions.yaml`, `values/`, `resources/`, `manifests/`, `environments/`, `charts/` |
| `templates/oci-foundation-instance/` | The template of a private instance |
| `scripts/`, `scripts/lib/` | The scripts behind every `mise` task |
| `test/unit/`, `test/e2e/` | Shell unit tests; the resources of the end to end suite on kind |
| `docs/` | Operator documentation; `docs/reference/` is generated |
| `website/` | https://ocf.pyahu.io: Astro landing page (`src/pages/index.astro`) and Starlight docs (`src/content/docs/docs/*.md`) |

## Generated files: never edit by hand

`docs/reference/components.md` and `docs/reference/compatibility.md` come from `scripts/generate-docs.sh`
(`mise run docs:generate`). It reads `kubernetes/production-base/versions.yaml`, the local `Chart.yaml` files,
`terraform/provider-contract.yaml`, the environments and `mise.toml`. `mise run ci:docs` fails when they are stale.

## Commands

```sh
mise trust && mise install && mise run doctor
mise run ci:docs          # generated references, punctuation, links and the site
mise run ci:scripts       # source comment policy, shellcheck, shell unit tests
mise run ci:terraform     # fmt, validate and tflint for every stack
mise run ci:kubernetes    # helmfile render and kubeconform
mise run ci:supply-chain  # immutable dependencies, vulnerability and IaC scans
mise run ci:e2e           # full base on a disposable kind cluster; needs Docker, about 15 minutes
mise run site:build       # npm ci, check and build of website/, then the Cloudflare contract
```

`.github/workflows/ci.yaml` runs the first five on every push to `main` and every pull request. `e2e.yaml` runs
the end to end suite when `kubernetes/`, `scripts/`, `test/e2e/` or `mise.toml` change.

## Rules

- Plan before apply. The plan, check and render tasks do not change cloud or Kubernetes resources. Apply tasks
  require `--yes` or interactive confirmation. Never pass `--yes` or apply a plan that a person has not
  reviewed: run the plan, show it and let the person apply it. Do not run an apply task until the target
  account, Terraform plan and Kubernetes context are correct. The same holds for `site:deploy`. A real
  installation uses a tested release tag, not `main`.
- Operational reasoning belongs in `docs/implementation-decisions.md`, not in source comments.
  `mise run ci:comments` enforces the narrow exceptions.
- Plain punctuation in documentation and site copy: no en or em dashes and no comma before "and".
  `ci:docs` checks Markdown, YAML and TOML files and the built site.
- Never commit real OCIDs, credentials, DNS names or customer identifiers. Real instances live in the gitignored
  `.local/` or in a private repository.
- Pin a component in `versions.yaml` with a `# renovate:` annotation. CONTRIBUTING.md lists the updates Renovate
  does not cover.
- Do not describe a planned provider as supported.
- The site's `docs/cli` page is a shorter page that links to the full `docs/cli.md`. A new site page goes in the
  `sections` list in `website/astro.config.mjs` with a one-line summary: that list builds the sidebar and
  `llms.txt`. Every site page is also served as Markdown at `<path>.md`.

## Commits and releases

CONTRIBUTING.md asks for Conventional Commits and one logical change per pull request. Releases use calver tags
(`vYYYY.M.PATCH`) with notes in `CHANGELOG.md`: move the entries under the dated heading, update every pinned
consumption example, run all checks and the full E2E suite, push, wait for CI on that commit, then tag it and
publish the GitHub release. Cloudflare Workers Builds deploys the site (Worker `open-cluster-foundation`,
`wrangler.toml`) on every push to `main`; see `docs/site.md`.

Part of [Pyahu Community](https://pyahu.io/docs).
