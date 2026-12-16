---
title: Getting started
description: Preview Helm charts locally and check an existing Kubernetes cluster before installation.
head:
  - tag: meta
    attrs:
      name: robots
      content: index, follow
---

Preview the starter profile without a cluster. For an existing cluster, [identify who manages each service](https://guides.pyahu.io/guides/cluster-services/) before you [check your target](#inspect-the-kubernetes-target). To create a new OKE cluster, [review the Terraform plans](#review-the-terraform-plans).

:::note[What we test]
CI exercises the Kubernetes base on Kind with Kubernetes 1.36.1. On a managed cluster, check which controllers the provider already owns.
:::

## Before you begin

Install Git and [mise](https://mise.jdx.dev/). Chart downloads need network access. The preview needs no cloud credentials or kubeconfig.

## Clone a tested release

Use an immutable release for a real installation. The current tested release is `v2026.9.0`.

```sh
git clone --branch v2026.9.0 --depth 1 \
  https://github.com/pyahu/open-cluster-foundation.git
cd open-cluster-foundation
```

## Install the pinned tools

```sh
mise trust
mise install
```

## Preview the charts

From the repository root, render the Helm releases to a local file. Keep generated manifests out of source control.

```sh
mise exec -- helmfile -f kubernetes/production-base/helmfile.yaml.gotmpl -e starter template > starter.yaml
grep '^kind:' starter.yaml | sort | uniq -c
```

Look for the controllers and Services for Envoy Gateway, cert-manager, Argo CD and monitoring. Compare the [profiles](/docs/cli/#profiles) if you also need data operators. This preview covers Helm charts only. The installer also manages namespaces, the Gateway, policies and monitoring resources. Do not apply the preview file.

## Inspect the Kubernetes target

Use a dedicated kubeconfig. Select the intended context, then check it from the repository root.

```sh
kubectl config current-context
mise run k8s:base:check
```

Stop if the context is wrong. The check expects a default StorageClass and cluster administrator permissions. Review the detected installation mode and profile. Check the existing ingress, certificates, monitoring and GitOps controllers for overlapping ownership. Confirm that your CNI enforces NetworkPolicy and that your environment supports the gateway Service type.

For the full local render on this release, check that `helm plugin list` reports `diff` version `3.15.10`. Helm Diff is a separate plugin. The [component pins](https://github.com/pyahu/open-cluster-foundation/blob/v2026.9.0/kubernetes/production-base/versions.yaml) include its commit and archive checksums. If your plugin version differs, use a separate `HELM_PLUGINS` directory for this project.

```sh
mise run k8s:base:render -- --environment starter
```

The command prints the manifest path. Review it alongside the [installation procedure](https://github.com/pyahu/open-cluster-foundation/blob/v2026.9.0/kubernetes/production-base/README.md). For an existing installation, keep its recorded profile and follow the [upgrade procedure](https://github.com/pyahu/open-cluster-foundation/blob/main/docs/lifecycle.md#upgrade).

## Choose the next path

- [Review service ownership](/docs/architecture/) before changing a cluster.
- [Find a task](/docs/cli/) for checks, rendering and operations.

## Optional OCI provisioning

Only this path needs an OCI tenancy, a dedicated profile and permissions to create the requested resources.

## Prepare local input

Set up your OCI credentials as the [state bootstrap guide](https://github.com/pyahu/open-cluster-foundation/blob/main/terraform/oci/bootstrap-state/README.md#1-oci-credentials) shows, then copy the example variable files. Git ignores the local copies.

```sh
cp terraform/oci/bootstrap-state/terraform.tfvars.example \
  terraform/oci/bootstrap-state/terraform.tfvars
cp terraform/oci/foundation/terraform.tfvars.example \
  terraform/oci/foundation/terraform.tfvars
```

Fill them with values from your tenancy. Keep credentials, OCIDs and customer names out of committed examples.

## Review the Terraform plans

**New installation.** Preview the state bucket first.

```sh
mise run oci:state:plan
```

Stop here if you only want to inspect the proposed resources. Creating the bucket is a separate step in the [state bootstrap guide](https://github.com/pyahu/open-cluster-foundation/blob/main/terraform/oci/bootstrap-state/README.md).

**Existing state bucket and backend.** Check that `terraform/oci/foundation/backend.hcl` points to the intended bucket. Then preview the network, node pools and OKE cluster.

```sh
mise run oci:cluster:plan
```

Follow the [OCI guides](https://github.com/pyahu/open-cluster-foundation/tree/main/terraform/oci) when you are ready to apply either layer.
