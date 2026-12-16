# Azure provider

Status: **experimental**. Azure is not a supported Pyahu K8s provider. The AKS module
passes formatting, validation, linting, standalone packaging, the generated
provider contract conformance test and its own mock tests, but it has not been
applied to a real subscription yet. Mock tests prove the Terraform logic and
the contract shape; they do not prove that AKS accepts the configuration or
that the Kubernetes base works on it. Use it to evaluate, not to run
production.

## What exists

- [`terraform/modules/azure-aks-foundation`](../terraform/modules/azure-aks-foundation/README.md):
  virtual network, node subnet and network security group, ingress public IP,
  control plane and kubelet identities, AKS with Azure CNI Overlay and Cilium,
  Microsoft Entra ID with Azure RBAC, a system node pool, optional user node
  pools and an optional Azure Container Registry with AcrPull for kubelet.
- [`terraform/azure/bootstrap-state`](../terraform/azure/bootstrap-state/README.md):
  the Storage account for remote state, reachable only with Microsoft Entra ID
  from allowlisted addresses.
- [`terraform/azure/foundation`](../terraform/azure/foundation/README.md):
  the entrypoint that creates the cluster resource group and calls the module.
- Kubernetes base support: provider detection from node IDs, no Pyahu K8s
  metrics-server on AKS and the Envoy Gateway binding in
  [`resources/azure/envoyproxy-azure-lb.yaml`](../kubernetes/production-base/resources/azure/envoyproxy-azure-lb.yaml).
- `mise run azure:*` tasks for state, cluster plan, apply, destroy and a
  `kubelogin` kubeconfig. See the [CLI guide](cli.md#azure-experimental).

## How the pieces map to OCI

| Concern | OCI | Azure |
| --- | --- | --- |
| Isolation boundary | Compartment | Resource group |
| Network | VCN with four subnets | Virtual network with one node subnet; pods use the overlay `pod_cidr` |
| Pod networking and NetworkPolicy | VCN-native pods | Azure CNI Overlay with Cilium |
| API access | Private endpoint and Bastion by default | Public endpoint restricted to `api_endpoint_allowed_cidrs` |
| Kubeconfig credential | `oci ce` token | `kubelogin` with the `az login` session |
| Ingress load balancer | Network Load Balancer bound by NSG OCID | Azure load balancer bound to a Terraform public IP |
| Default StorageClass | `oci-bv` | `default` (managed-csi, Standard SSD) |
| Remote state | Object Storage bucket | Storage account with Entra-only access |
| Container registry | Not managed | Optional Azure Container Registry |

Everything installed by `k8s:base:apply` is the same artifact on both clouds.
The base changes behavior only where AKS requires it: metrics-server is
skipped because AKS manages one.

## Evaluate it

The smallest useful cluster is the example in
`terraform/azure/foundation/terraform.tfvars.example`: Free control plane tier
and one pool of two `Standard_D2as_v5` nodes that runs system and workload
Pods together. It is sized for the `production` profile with one Prometheus
and one Alertmanager replica plus a small application. AKS reserves kubelet
memory in proportion to `max_pods`, so the example lowers it to 40.

1. Prepare access, resource providers and remote state with
   [bootstrap-state](../terraform/azure/bootstrap-state/README.md). Check the
   regional vCPU quota first; Free Trial subscriptions cannot raise it.
2. Plan and apply the cluster, then write the kubeconfig:

   ```sh
   mise run azure:cluster:plan
   mise run azure:cluster:apply
   mise run azure:kubeconfig
   export KUBECONFIG="$HOME/.kube/<cluster-name>.yaml"
   ```

3. Install the base. The provider is detected; stating it guards against the
   wrong context:

   ```sh
   mise run k8s:base:check -- --provider azure
   mise run k8s:base:apply -- --provider azure --environment production
   ```

4. Bind Envoy Gateway to the reserved public IP as described in the
   [production base guide](../kubernetes/production-base/README.md#7-install-the-selected-foundation),
   then use the `ingress_public_ip.fqdn` output as the HTTP-01 hostname.

## What works without object storage

Azure Blob Storage does not speak the S3 API. The Pyahu K8s durable observability
and backup paths are written for S3.

| Component | Status on Azure |
| --- | --- |
| Prometheus, Loki and Tempo in `starter` and `production` | Work on persistent volumes from the default StorageClass |
| `production-ha` with Thanos and object-store Loki and Tempo | Not supported |
| CloudNativePG clusters | Work on persistent volumes; use `storageClass: managed-csi-premium` for databases |
| CloudNativePG WAL archive, base backups and point-in-time recovery | Not available; the Barman Cloud examples target S3 |
| Logical dumps | Work as described in [logical dump and restore](../kubernetes/production-base/resources/cnpg/logical-dump-restore.md) |

CSI volume snapshots exist on AKS but live in the node resource group, which
is deleted with the cluster, so they are not a backup.

Azure disks are zonal. A Pod with a disk stays in that disk's zone. Each VM
size also limits how many data disks a node attaches; check the limit of the
chosen size before adding stateful workloads.

## Cost

These resources are billed while they exist. Prices depend on region and
agreement; use the [Azure pricing calculator](https://azure.microsoft.com/pricing/calculator/).

| Resource | Example size | Pricing |
| --- | --- | --- |
| AKS control plane | Free tier in the example, Standard by default | [AKS](https://azure.microsoft.com/pricing/details/kubernetes-service/) |
| Node VMs | 2 x `Standard_D2as_v5` | [Linux VMs](https://azure.microsoft.com/pricing/details/virtual-machines/linux/) |
| OS and data disks | 2 x 64 GiB OS disks plus every PersistentVolume | [Managed disks](https://azure.microsoft.com/pricing/details/managed-disks/) |
| Standard load balancer | One, created by AKS | [Load Balancer](https://azure.microsoft.com/pricing/details/load-balancer/) |
| Public IPv4 addresses | Outbound IP and ingress IP | [IP addresses](https://azure.microsoft.com/pricing/details/ip-addresses/) |
| Container registry | Basic, only when enabled | [Container Registry](https://azure.microsoft.com/pricing/details/container-registry/) |
| State Storage account | ZRS, a few megabytes | [Blob Storage](https://azure.microsoft.com/pricing/details/storage/blobs/) |
| Outbound data transfer | Usage based | [Bandwidth](https://azure.microsoft.com/pricing/details/bandwidth/) |

No Log Analytics workspace, Container Insights, Defender plan, NAT Gateway or
Bastion is created.

To stop paying, destroy the foundation:

```sh
mise run azure:cluster:destroy
```

It plans the destruction and applies it only after confirmation. Deleting the
cluster deletes its node resource group with every VM, disk, load balancer
and outbound IP. Check what remains with
`az resource list --resource-group <cluster-name> --output table`. The state
account is protected by `prevent_destroy` and costs little; delete it by hand
when the evaluation is over.

`az aks stop` stops the VMs and the control plane, but disks, public IPs, the
load balancer and the registry keep billing.

## What is missing

- Live integration evidence: an apply, a base installation, a workload test
  and a destroy.
- Private API endpoint and an access path to it.
- Diagnostic settings, control plane logs and virtual network flow logs.
- Cluster autoscaler or Node Auto Provisioning.
- Workload identity, Key Vault integration and external DNS.
- Azure Blob configurations for Loki, Tempo, Thanos and CloudNativePG
  backups. Without them `production-ha` is unavailable.
- A private instance template and `azure:instance:*` tasks.

The provider moves to `implemented` only after live evidence is recorded in
[`terraform/provider-contract.yaml`](../terraform/provider-contract.yaml).
