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
  Entra ID with Azure RBAC, a system node pool, optional user node pools and an
  optional Azure Container Registry with AcrPull for the kubelet identity.
- [`terraform/azure/bootstrap-state`](../terraform/azure/bootstrap-state/README.md):
  the Storage account for remote state, reachable only with Microsoft Entra ID
  from allowlisted addresses.
- [`terraform/azure/foundation`](../terraform/azure/foundation/README.md):
  the entrypoint that creates the cluster resource group and calls the module.
- Kubernetes base support: provider detection from node IDs, no OCF
  metrics-server on AKS and the Envoy Gateway binding in
  [`resources/azure/envoyproxy-azure-lb.yaml`](../kubernetes/production-base/resources/azure/envoyproxy-azure-lb.yaml).
- `mise run azure:*` tasks for state, cluster plan, apply, destroy and a
  `kubelogin` kubeconfig. See the [CLI guide](cli.md#azure-experimental).

## What is missing

- Live integration evidence: an apply, a base installation, a workload test
  and a destroy.
- Private API endpoint, diagnostic and flow logs, cluster autoscaler, workload
  identity, Key Vault, external DNS and object storage for Loki, Tempo, Thanos
  and CloudNativePG backups.
- A private instance template.

This page lists the remaining gaps until the provider has live evidence.
