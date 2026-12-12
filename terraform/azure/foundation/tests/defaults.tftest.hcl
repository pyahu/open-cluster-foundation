mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      object_id       = "00000000-0000-0000-0000-000000000002"
      subscription_id = "00000000-0000-0000-0000-000000000003"
      tenant_id       = "00000000-0000-0000-0000-000000000004"
    }
  }

  mock_resource "azurerm_resource_group" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000003/resourceGroups/example-prod"
    }
  }

  mock_resource "azurerm_virtual_network" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000003/resourceGroups/example-prod/providers/Microsoft.Network/virtualNetworks/example-prod-vnet"
    }
  }

  mock_resource "azurerm_subnet" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000003/resourceGroups/example-prod/providers/Microsoft.Network/virtualNetworks/example-prod-vnet/subnets/nodes"
    }
  }

  mock_resource "azurerm_network_security_group" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000003/resourceGroups/example-prod/providers/Microsoft.Network/networkSecurityGroups/example-prod-nodes-nsg"
    }
  }

  mock_resource "azurerm_public_ip" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000003/resourceGroups/example-prod/providers/Microsoft.Network/publicIPAddresses/example-prod-ingress"
    }
  }

  mock_resource "azurerm_user_assigned_identity" {
    defaults = {
      id           = "/subscriptions/00000000-0000-0000-0000-000000000003/resourceGroups/example-prod/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example-prod-control-plane"
      principal_id = "00000000-0000-0000-0000-000000000005"
    }
  }

  mock_resource "azurerm_container_registry" {
    defaults = {
      id           = "/subscriptions/00000000-0000-0000-0000-000000000003/resourceGroups/example-prod/providers/Microsoft.ContainerRegistry/registries/exampleprodregistry"
      login_server = "exampleprodregistry.azurecr.io"
    }
  }

  mock_resource "azurerm_kubernetes_cluster" {
    defaults = {
      id                  = "/subscriptions/00000000-0000-0000-0000-000000000003/resourceGroups/example-prod/providers/Microsoft.ContainerService/managedClusters/example-prod"
      node_resource_group = "example-prod-nodes"
    }
  }

  mock_resource "azurerm_kubernetes_cluster_node_pool" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000003/resourceGroups/example-prod/providers/Microsoft.ContainerService/managedClusters/example-prod/agentPools/worker"
    }
  }
}

variables {
  subscription_id            = "00000000-0000-0000-0000-000000000003"
  location                   = "centralindia"
  cluster_name               = "example-prod"
  kubernetes_version         = "1.36.1"
  api_endpoint_allowed_cidrs = ["203.0.113.10/32"]
}

run "recommended_defaults" {
  command = apply

  assert {
    condition     = azurerm_resource_group.this.name == "example-prod" && output.kubeconfig.resource_group_name == "example-prod"
    error_message = "The entrypoint must create a resource group named after the cluster."
  }

  assert {
    condition     = module.foundation.provider_contract.cluster.api_endpoint_public_enabled == true && output.kubeconfig.endpoint == "PUBLIC_ENDPOINT"
    error_message = "The entrypoint must publish the allowlisted public endpoint."
  }

  assert {
    condition = (
      length(output.provider_contract.node_pools.system.taints) == 1 &&
      output.provider_contract.node_pools.worker.size == 3 &&
      output.provider_contract.capabilities.container_registry == false
    )
    error_message = "The entrypoint must separate system add-ons from three general workers by default."
  }

  assert {
    condition     = output.node_resource_group == "example-prod-nodes"
    error_message = "The entrypoint must expose the AKS node resource group."
  }
}

run "container_registry" {
  command = apply

  variables {
    container_registry = {
      enabled = true
    }
  }

  assert {
    condition     = output.container_registry.login_server == "exampleprodregistry.azurecr.io" && output.provider_contract.container_registry.login_server == "exampleprodregistry.azurecr.io"
    error_message = "An enabled registry must be published by the entrypoint and the provider contract."
  }

  assert {
    condition     = output.kubelet_identity.principal_id == "00000000-0000-0000-0000-000000000005"
    error_message = "The entrypoint must expose the kubelet identity that receives AcrPull."
  }
}

run "evaluation_settings" {
  command = plan

  variables {
    sku_tier = "Free"
    system_node_pool = {
      vm_size              = "Standard_D2as_v5"
      size                 = 2
      max_pods             = 40
      os_disk_size_gb      = 64
      only_critical_addons = false
    }
    node_pools = {}
  }

  assert {
    condition     = keys(module.foundation.provider_contract.node_pools) == ["system"] && length(module.foundation.provider_contract.node_pools.system.taints) == 0
    error_message = "The evaluation example must run workloads on a single untainted pool."
  }
}
