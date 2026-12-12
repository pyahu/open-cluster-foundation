# Azure Foundation

Experimental. Provisions an AKS foundation on Azure with the
[`azure-aks-foundation`](../../modules/azure-aks-foundation/README.md) module.
It has not been applied with live evidence yet; see
[Azure provider](../../../docs/azure.md) for the status and the missing parts.

The stack creates a resource group named after the cluster and calls the
module inside it. AKS creates a second resource group, `<cluster>-nodes`, for
the node scale sets, disks and load balancer; it is deleted with the cluster.

## 1. Prerequisites

- The Azure access and remote state from
  [bootstrap-state](../bootstrap-state/README.md).
- Enough regional vCPU quota for the node pools.

## 2. Discover values

Kubernetes versions offered in the region:

```sh
az aks get-versions --location centralindia --output table
```

vCPU quota and usage for the VM family:

```sh
az vm list-usage --location centralindia --output table | grep -i -E 'total regional|DASv5'
```

Your public IP for the API allowlist:

```sh
curl -fsSL https://ifconfig.me
```

## 3. Configure

```sh
cd terraform/azure/foundation
cp terraform.tfvars.example terraform.tfvars
```

`backend.hcl` comes from the bootstrap output. The example tfvars describe a
small evaluation cluster: Free control plane tier and one pool of two
`Standard_D2as_v5` nodes that runs system and workload Pods together. The
variable defaults describe the production shape instead: Standard tier, a
system pool reserved for AKS add-ons and three `Standard_D4as_v5` workers.

## 4. Plan and apply

From the repository root:

```sh
mise run azure:cluster:plan
mise run azure:cluster:apply
mise run azure:kubeconfig
export KUBECONFIG="$HOME/.kube/<cluster-name>.yaml"
kubectl get nodes
```

Review the plan before applying it. Every node, disk, public IP and the load
balancer are billed while they exist. The kubeconfig holds no credential: on
first use `kubelogin` takes a token from the `az login` session. The cluster
accepts it only for identities with an AKS RBAC role.

To remove everything this stack created:

```sh
mise run azure:cluster:destroy
```

It plans the destruction, shows the plan and applies it only after you type
`apply`. The state account from bootstrap-state is kept.

## 5. Outputs

- `kubeconfig`: inputs for kubeconfig generation.
- `ingress_public_ip`: the static address and its
  `<label>.<region>.cloudapp.azure.com` name for Envoy Gateway.
- `ingress_service_annotations`: the annotations that bind the Envoy Service
  to that address.
- `container_registry`: the registry `login_server` when
  `container_registry.enabled` is true.
- `provider_contract`: the normalized OCF contract.
