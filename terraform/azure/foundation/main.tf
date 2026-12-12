resource "azurerm_resource_group" "this" {
  name     = coalesce(var.resource_group_name, var.cluster_name)
  location = var.location
  tags     = var.tags
}

module "foundation" {
  source = "../../modules/azure-aks-foundation"

  resource_group_name = azurerm_resource_group.this.name
  location            = azurerm_resource_group.this.location

  cluster_name                = var.cluster_name
  kubernetes_version          = var.kubernetes_version
  sku_tier                    = var.sku_tier
  api_endpoint_public_enabled = var.api_endpoint_public_enabled
  api_endpoint_allowed_cidrs  = var.api_endpoint_allowed_cidrs
  ingress_allowed_cidrs       = var.ingress_allowed_cidrs
  vnet_cidr                   = var.vnet_cidr
  subnet_cidrs                = var.subnet_cidrs
  pod_cidr                    = var.pod_cidr
  service_cidr                = var.service_cidr
  system_node_pool            = var.system_node_pool
  node_pools                  = var.node_pools
  cluster_admin_principal_ids = var.cluster_admin_principal_ids
  node_os_maintenance_window  = var.node_os_maintenance_window
  ingress_dns_label           = var.ingress_dns_label
  container_registry          = var.container_registry
  tags                        = var.tags
}
