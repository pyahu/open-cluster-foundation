# Changelog

## 0.1.0

- Initial experimental Azure AKS foundation module candidate.
- Creates a virtual network with a node subnet and its network security group,
  a static ingress public IP, a user-assigned control plane identity and an AKS
  cluster with Azure CNI Overlay, Cilium NetworkPolicy, Microsoft Entra ID with
  Azure RBAC and no local accounts.
- Creates a system node pool and optional user node pools with registered
  labels and taints.
- Creates a user-assigned kubelet identity and, optionally, an Azure Container
  Registry with AcrPull for that identity.
- Publishes the Open Cluster Foundation provider contract version 1.1.0.
