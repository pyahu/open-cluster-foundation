terraform {
  required_version = ">= 1.12.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

resource "azurerm_resource_group" "this" {
  name     = var.cluster_name
  location = var.location
  tags = {
    managed_by = "terraform"
  }
}

module "foundation" {
  source = "../.."

  resource_group_name        = azurerm_resource_group.this.name
  location                   = azurerm_resource_group.this.location
  cluster_name               = var.cluster_name
  kubernetes_version         = var.kubernetes_version
  sku_tier                   = "Free"
  api_endpoint_allowed_cidrs = var.api_endpoint_allowed_cidrs
  ingress_allowed_cidrs      = var.ingress_allowed_cidrs
  vnet_cidr                  = var.vnet_cidr
  subnet_cidrs               = var.subnet_cidrs
  system_node_pool = {
    vm_size              = "Standard_D2as_v5"
    size                 = 2
    max_pods             = 40
    os_disk_size_gb      = 64
    only_critical_addons = false
  }
  tags = {
    managed_by = "terraform"
  }
}
