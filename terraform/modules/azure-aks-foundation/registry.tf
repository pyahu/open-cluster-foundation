locals {
  container_registry_name = coalesce(
    var.container_registry.name,
    substr("${replace(var.cluster_name, "-", "")}${local.naming_suffix}", 0, 50),
  )
}

resource "azurerm_container_registry" "this" {
  count = var.container_registry.enabled ? 1 : 0

  name                = local.container_registry_name
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = var.container_registry.sku
  admin_enabled       = false
  tags                = local.tags
}

resource "azurerm_role_assignment" "kubelet_acr_pull" {
  count = var.container_registry.enabled ? 1 : 0

  scope                = azurerm_container_registry.this[0].id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_user_assigned_identity.kubelet.principal_id
  principal_type       = "ServicePrincipal"
}
