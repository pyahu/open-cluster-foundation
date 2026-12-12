data "azurerm_client_config" "current" {}

resource "random_id" "account_suffix" {
  byte_length = 3
}

locals {
  resource_group_name  = coalesce(var.resource_group_name, "${var.name_prefix}-tfstate")
  storage_account_name = "${var.name_prefix}tfstate${random_id.account_suffix.hex}"
  storage_ip_rules     = [for cidr in var.allowed_cidrs : endswith(cidr, "/32") ? trimsuffix(cidr, "/32") : cidr]
  state_principal_ids  = toset(length(var.state_principal_ids) > 0 ? var.state_principal_ids : [data.azurerm_client_config.current.object_id])

  tags = merge(var.tags, {
    blueprint = "azure-bootstrap-state"
  })
}

resource "azurerm_resource_group" "state" {
  name     = local.resource_group_name
  location = var.location
  tags     = local.tags
}

resource "azurerm_storage_account" "state" {
  name                              = local.storage_account_name
  resource_group_name               = azurerm_resource_group.state.name
  location                          = azurerm_resource_group.state.location
  account_kind                      = "StorageV2"
  account_tier                      = "Standard"
  account_replication_type          = var.replication_type
  min_tls_version                   = "TLS1_2"
  https_traffic_only_enabled        = true
  shared_access_key_enabled         = false
  default_to_oauth_authentication   = true
  allow_nested_items_to_be_public   = false
  cross_tenant_replication_enabled  = false
  infrastructure_encryption_enabled = true
  public_network_access             = "Enabled"
  tags                              = local.tags

  blob_properties {
    versioning_enabled = true

    delete_retention_policy {
      days = 30
    }

    container_delete_retention_policy {
      days = 30
    }
  }

  network_rules {
    default_action = "Deny"
    bypass         = ["AzureServices"]
    ip_rules       = local.storage_ip_rules
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_storage_container" "state" {
  name                  = "tfstate"
  storage_account_id    = azurerm_storage_account.state.id
  container_access_type = "private"
}

resource "azurerm_role_assignment" "state_data" {
  for_each = local.state_principal_ids

  scope                = azurerm_storage_account.state.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = each.value
}
