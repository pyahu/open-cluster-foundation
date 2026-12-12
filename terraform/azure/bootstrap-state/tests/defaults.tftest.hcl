mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      object_id       = "00000000-0000-0000-0000-000000000002"
      subscription_id = "00000000-0000-0000-0000-000000000003"
      tenant_id       = "00000000-0000-0000-0000-000000000004"
    }
  }
}

mock_provider "random" {
  override_during = plan

  mock_resource "random_id" {
    defaults = {
      hex = "a1b2c3"
    }
  }
}

variables {
  subscription_id = "00000000-0000-0000-0000-000000000003"
  location        = "centralindia"
  allowed_cidrs   = ["203.0.113.10/32", "198.51.100.0/24"]
}

run "recommended_defaults" {
  command = plan

  assert {
    condition = (
      azurerm_storage_account.state.shared_access_key_enabled == false &&
      azurerm_storage_account.state.default_to_oauth_authentication == true &&
      azurerm_storage_account.state.allow_nested_items_to_be_public == false &&
      azurerm_storage_account.state.min_tls_version == "TLS1_2" &&
      azurerm_storage_account.state.account_replication_type == "ZRS"
    )
    error_message = "The state account must use Entra authentication only, TLS 1.2 and zone-redundant storage."
  }

  assert {
    condition = (
      azurerm_storage_account.state.blob_properties[0].versioning_enabled == true &&
      azurerm_storage_account.state.blob_properties[0].delete_retention_policy[0].days == 30 &&
      azurerm_storage_account.state.blob_properties[0].container_delete_retention_policy[0].days == 30
    )
    error_message = "State blobs must be versioned and recoverable for 30 days."
  }

  assert {
    condition     = azurerm_storage_account.state.network_rules[0].default_action == "Deny" && toset(azurerm_storage_account.state.network_rules[0].ip_rules) == toset(["203.0.113.10", "198.51.100.0/24"])
    error_message = "The storage firewall must deny by default and admit only allowed_cidrs, with /32 written as an address."
  }

  assert {
    condition     = azurerm_storage_container.state.container_access_type == "private" && azurerm_resource_group.state.name == "ocfazure-tfstate" && azurerm_storage_account.state.name == "ocfazuretfstatea1b2c3"
    error_message = "The state container must be private in the default resource group."
  }

  assert {
    condition     = keys(azurerm_role_assignment.state_data) == ["00000000-0000-0000-0000-000000000002"] && azurerm_role_assignment.state_data["00000000-0000-0000-0000-000000000002"].role_definition_name == "Storage Blob Data Contributor"
    error_message = "The identity running Terraform must receive data access to the state account."
  }

  assert {
    condition     = strcontains(output.backend_hcl, "use_azuread_auth     = true") && strcontains(output.backend_hcl, "key                  = \"azure/foundation/terraform.tfstate\"")
    error_message = "The generated backend must use Entra authentication and the foundation state key."
  }
}

run "reject_empty_firewall" {
  command = plan

  variables {
    allowed_cidrs = []
  }

  expect_failures = [var.allowed_cidrs]
}
