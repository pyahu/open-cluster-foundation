# Azure provider

Status: **experimental**. Azure is not a supported OCF provider. The AKS module
passes formatting, validation, linting, standalone packaging and mock contract
tests, but it has not been applied to a real subscription yet. Mock tests
prove the Terraform logic and the provider contract shape; they do not prove
that AKS accepts the configuration or that the Kubernetes base works on it.

## What exists

- [`terraform/modules/azure-aks-foundation`](../terraform/modules/azure-aks-foundation/README.md):
  virtual network, node subnet and network security group, ingress public IP,
  control plane identity, AKS with Azure CNI Overlay and Cilium, Microsoft
  Entra ID with Azure RBAC, a system node pool and optional user node pools.

## What is missing

- Live integration evidence: an apply, a base installation, a workload test
  and a destroy.
- The remote state bootstrap and the `terraform/azure/foundation` entrypoint.
- `mise` tasks and kubeconfig generation with `kubelogin`.
- The Kubernetes base adjustments for AKS: the Envoy Gateway binding to the
  Azure load balancer and the managed metrics-server.
- Optional Azure Container Registry.
- Private API endpoint, diagnostic and flow logs, cluster autoscaler, workload
  identity, Key Vault, external DNS and object storage for Loki, Tempo, Thanos
  and CloudNativePG backups.
- A private instance template.

This page lists the remaining gaps until the provider has live evidence.
