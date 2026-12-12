output "resource_group_name" {
  description = "Resource group that holds the cluster resources managed by Terraform."
  value       = azurerm_resource_group.this.name
}

output "cluster_id" {
  description = "AKS cluster resource ID."
  value       = module.foundation.cluster_id
}

output "node_resource_group" {
  description = "Resource group managed by AKS for nodes, disks and load balancers."
  value       = module.foundation.node_resource_group
}

output "node_pool_ids" {
  description = "AKS node pool resource IDs keyed by pool name."
  value       = module.foundation.node_pool_ids
}

output "vnet_id" {
  description = "Virtual network resource ID."
  value       = module.foundation.vnet_id
}

output "subnet_ids" {
  description = "Subnet resource IDs."
  value       = module.foundation.subnet_ids
}

output "network_security_group_ids" {
  description = "Network security group resource IDs managed by Terraform."
  value       = module.foundation.network_security_group_ids
}

output "control_plane_identity" {
  description = "User-assigned managed identity used by the AKS control plane."
  value       = module.foundation.control_plane_identity
}

output "kubelet_identity" {
  description = "User-assigned managed identity used by kubelet to pull images."
  value       = module.foundation.kubelet_identity
}

output "container_registry" {
  description = "Azure Container Registry created for the cluster, or null."
  value       = module.foundation.container_registry
}

output "ingress_public_ip" {
  description = "Static public IP and Azure DNS name reserved for Envoy Gateway."
  value       = module.foundation.ingress_public_ip
}

output "ingress_service_annotations" {
  description = "Annotations that bind the Envoy Gateway Service to the reserved ingress public IP."
  value       = module.foundation.ingress_service_annotations
}

output "kubeconfig" {
  description = "Structured inputs used by scripts/azure-foundation.sh kubeconfig."
  value       = module.foundation.kubeconfig
}

output "provider_contract" {
  description = "Provider-neutral Open Cluster Foundation contract for composition and conformance tests."
  value       = module.foundation.provider_contract
}
