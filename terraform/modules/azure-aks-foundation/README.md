# Azure AKS Foundation Module

Experimental implementation module for an Azure Kubernetes Service (AKS)
foundation. It is not supported for production: it passes the static and mock
contract checks, but no live integration evidence exists yet. See
[Azure provider status](../../../docs/azure.md) for what is missing.

The module candidate version is `0.1.0` and it implements OCF provider
contract `1.1.0` through the `provider_contract` output. It is self-contained
and can be packaged with:

```sh
scripts/package-terraform-module.sh azure-aks-foundation /absolute/output/path
```

Public Registry publication would require the dedicated repository
`terraform-azurerm-aks-foundation`. No Registry address is claimed as
published.

## What it creates

The caller provides an existing resource group. The module creates:

- A virtual network and one node subnet. Pods use the Azure CNI Overlay
  `pod_cidr`, so they do not consume subnet addresses.
- A network security group on the node subnet that admits TCP 80 and 443 from
  `ingress_allowed_cidrs`. Azure's default rules keep traffic inside the
  virtual network and from the Azure load balancer probes.
- A static Standard public IP with an Azure DNS label for the Envoy Gateway
  load balancer, so the address survives Service recreation.
- A user-assigned managed identity for the control plane with Network
  Contributor on the node subnet and the ingress IP.
- A user-assigned managed identity for kubelet. The control plane receives
  Managed Identity Operator on it.
- Optionally, an Azure Container Registry with AcrPull for the kubelet
  identity, so nodes pull private images without credentials.
- An AKS cluster with a public API endpoint restricted to
  `api_endpoint_allowed_cidrs`, Microsoft Entra ID authentication, Azure RBAC
  for Kubernetes authorization and local accounts disabled.
- A system node pool and optional user node pools.

## Azure choices

| Choice | Why |
| --- | --- |
| Azure CNI Overlay with Cilium | Cilium enforces Kubernetes NetworkPolicy, which the OCF base depends on. Overlay keeps pod addresses out of the virtual network. |
| User-assigned control plane identity | It exists before the cluster, so its role assignments are in place when AKS first configures the network. |
| User-assigned kubelet identity | AcrPull is granted before the nodes exist, so the first image pull does not race the role assignment. |
| Entra ID with Azure RBAC, no local accounts | Access is granted and revoked as Azure role assignments; there is no static admin certificate in a kubeconfig. |
| Explicit patch version and no automatic upgrade channel | Kubernetes changes only through a reviewed plan. Node images still update weekly in `node_os_maintenance_window`. |
| Standard load balancer outbound | A stable egress IP without a NAT Gateway charge. |
| `Manual` node provisioning | Node pools are declared here; Node Auto Provisioning and the cluster autoscaler are not implemented. |

## Node pools

`system_node_pool` is required by AKS. With `only_critical_addons = true`
(the default) it carries `CriticalAddonsOnly=true:NoSchedule` and runs only
AKS system Pods, so workloads need a user pool in `node_pools`. An evaluation
cluster can set `only_critical_addons = false` and run everything on one pool.

`node_pools` keys follow AKS rules: up to 12 lowercase alphanumeric characters.
Labels and taints are applied by AKS at node registration. A pool named
`database` must carry `open-cluster-foundation.io/workload=database` and
`workload.open-cluster-foundation.io/database=true:NoSchedule`, the scheduling
contract used by the CloudNativePG examples.

Lower `max_pods` on small nodes: AKS reserves kubelet memory in proportion to
it.

## Container registry

`container_registry = { enabled = true }` creates a registry with admin
credentials disabled. Its name defaults to the cluster name without hyphens
plus a short deterministic suffix, because registry names are global. `Basic`
is the cheapest tier; new Azure free accounts include one `Standard` registry
for 12 months. The `container_registry` output and the optional contract
field carry its `login_server`.

## Not implemented

Private API endpoint, diagnostic and flow logs, cluster autoscaler, workload
identity, Key Vault integration and object storage are outside this version.
