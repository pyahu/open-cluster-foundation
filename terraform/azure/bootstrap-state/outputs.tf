output "resource_group_name" {
  description = "Resource group of the Terraform state account."
  value       = azurerm_resource_group.state.name
}

output "storage_account_name" {
  description = "Storage account used by the Terraform backend."
  value       = azurerm_storage_account.state.name
}

output "container_name" {
  description = "Blob container that stores Terraform state."
  value       = azurerm_storage_container.state.name
}

output "backend_hcl" {
  description = "Backend config written to terraform/azure/foundation/backend.hcl."
  value = join("\n", [
    "resource_group_name  = \"${azurerm_resource_group.state.name}\"",
    "storage_account_name = \"${azurerm_storage_account.state.name}\"",
    "container_name       = \"${azurerm_storage_container.state.name}\"",
    "key                  = \"azure/foundation/terraform.tfstate\"",
    "subscription_id      = \"${var.subscription_id}\"",
    "use_azuread_auth     = true",
  ])
}
