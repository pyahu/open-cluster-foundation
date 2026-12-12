mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      client_id       = "00000000-0000-0000-0000-000000000001"
      object_id       = "00000000-0000-0000-0000-000000000002"
      subscription_id = "00000000-0000-0000-0000-000000000003"
      tenant_id       = "00000000-0000-0000-0000-000000000004"
    }
  }
}

variables {
  resource_group_name        = "example-prod"
  location                   = "centralindia"
  cluster_name               = "example-prod"
  kubernetes_version         = "1.36.1"
  api_endpoint_allowed_cidrs = ["203.0.113.10/32"]
  ingress_allowed_cidrs      = ["0.0.0.0/0"]
  vnet_cidr                  = "10.42.0.0/16"
  subnet_cidrs = {
    nodes = "10.42.0.0/22"
  }
  system_node_pool = {
    vm_size = "Standard_D2as_v5"
    size    = 2
  }
  node_pools = {
    worker = {
      vm_size = "Standard_D4as_v5"
      size    = 2
      labels = {
        "node-pool" = "worker"
      }
    }
    database = {
      vm_size = "Standard_D4as_v5"
      size    = 1
      labels = {
        "open-cluster-foundation.io/workload" = "database"
      }
      taints = [
        {
          key    = "workload.open-cluster-foundation.io/database"
          value  = "true"
          effect = "NoSchedule"
        },
      ]
    }
  }
  tags = {}
}

run "production_contract" {
  command = plan

  assert {
    condition = (
      azurerm_kubernetes_cluster.this.network_profile[0].network_plugin == "azure" &&
      azurerm_kubernetes_cluster.this.network_profile[0].network_plugin_mode == "overlay" &&
      azurerm_kubernetes_cluster.this.network_profile[0].network_data_plane == "cilium" &&
      azurerm_kubernetes_cluster.this.network_profile[0].network_policy == "cilium" &&
      azurerm_kubernetes_cluster.this.network_profile[0].outbound_type == "loadBalancer" &&
      azurerm_kubernetes_cluster.this.network_profile[0].dns_service_ip == "10.96.0.10"
    )
    error_message = "The cluster must use Azure CNI Overlay with Cilium NetworkPolicy enforcement."
  }

  assert {
    condition = (
      azurerm_kubernetes_cluster.this.local_account_disabled == true &&
      azurerm_kubernetes_cluster.this.azure_active_directory_role_based_access_control[0].azure_rbac_enabled == true &&
      azurerm_kubernetes_cluster.this.azure_active_directory_role_based_access_control[0].tenant_id == "00000000-0000-0000-0000-000000000004" &&
      azurerm_kubernetes_cluster.this.run_command_enabled == false
    )
    error_message = "The cluster must authenticate through Microsoft Entra ID with Azure RBAC and no local accounts."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.private_cluster_enabled == false && toset(azurerm_kubernetes_cluster.this.api_server_access_profile[0].authorized_ip_ranges) == toset(["203.0.113.10/32"])
    error_message = "The public API endpoint must be restricted to api_endpoint_allowed_cidrs."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.automatic_upgrade_channel == null && azurerm_kubernetes_cluster.this.node_os_upgrade_channel == "NodeImage" && azurerm_kubernetes_cluster.this.kubernetes_version == "1.36.1"
    error_message = "Kubernetes upgrades must only happen through a reviewed plan."
  }

  assert {
    condition = (
      azurerm_kubernetes_cluster.this.default_node_pool[0].only_critical_addons_enabled == true &&
      azurerm_kubernetes_cluster.this.default_node_pool[0].node_count == 2 &&
      azurerm_kubernetes_cluster.this.default_node_pool[0].node_labels["open-cluster-foundation.io/node-pool"] == "system" &&
      azurerm_kubernetes_cluster.this.node_resource_group == "example-prod-nodes"
    )
    error_message = "The system pool must be reserved for critical add-ons by default."
  }

  assert {
    condition = (
      azurerm_kubernetes_cluster_node_pool.this["worker"].mode == "User" &&
      azurerm_kubernetes_cluster_node_pool.this["worker"].node_labels["open-cluster-foundation.io/node-pool"] == "worker" &&
      length(azurerm_kubernetes_cluster_node_pool.this["worker"].node_taints) == 0 &&
      azurerm_kubernetes_cluster_node_pool.this["database"].node_taints == tolist(["workload.open-cluster-foundation.io/database=true:NoSchedule"])
    )
    error_message = "User pools must carry the OCF pool label and the declared taints."
  }

  assert {
    condition = (
      azurerm_network_security_rule.ingress_http_https.access == "Allow" &&
      toset(azurerm_network_security_rule.ingress_http_https.destination_port_ranges) == toset(["80", "443"]) &&
      toset(azurerm_network_security_rule.ingress_http_https.source_address_prefixes) == toset(["0.0.0.0/0"])
    )
    error_message = "The node subnet NSG must admit HTTP and HTTPS only from ingress_allowed_cidrs."
  }

  assert {
    condition = (
      azurerm_role_assignment.control_plane_subnet.role_definition_name == "Network Contributor" &&
      azurerm_role_assignment.control_plane_ingress_ip.role_definition_name == "Network Contributor" &&
      azurerm_role_assignment.control_plane_kubelet_identity.role_definition_name == "Managed Identity Operator" &&
      keys(azurerm_role_assignment.cluster_admin) == ["00000000-0000-0000-0000-000000000002"]
    )
    error_message = "The control plane identity and the Terraform caller must receive their roles."
  }

  assert {
    condition     = azurerm_public_ip.ingress.sku == "Standard" && azurerm_public_ip.ingress.allocation_method == "Static" && startswith(azurerm_public_ip.ingress.domain_name_label, "example-prod-")
    error_message = "The ingress public IP must be static, Standard and carry a unique DNS label."
  }

  assert {
    condition = (
      output.provider_contract.schema_version == "1.1.0" &&
      output.provider_contract.provider.name == "azure" &&
      output.provider_contract.network.cidr == "10.42.0.0/16" &&
      output.provider_contract.cluster.api_endpoint_public_enabled == true &&
      length(output.provider_contract.node_pools.system.taints) == 1 &&
      output.provider_contract.node_pools.system.taints[0].key == "CriticalAddonsOnly" &&
      output.provider_contract.node_pools.system.taints[0].effect == "NoSchedule" &&
      output.provider_contract.node_pools.worker.size == 2 &&
      output.provider_contract.capabilities.container_registry == false &&
      output.provider_contract.kubeconfig.endpoint == "PUBLIC_ENDPOINT" &&
      output.provider_contract.kubeconfig.resource_group_name == "example-prod" &&
      output.provider_contract.container_registry == null
    )
    error_message = "The Azure module does not satisfy provider contract 1.1.0."
  }
}

run "single_pool_evaluation" {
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
    node_pools                  = {}
    cluster_admin_principal_ids = ["11111111-1111-1111-1111-111111111111", "22222222-2222-2222-2222-222222222222"]
    ingress_dns_label           = "example-eval"
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.sku_tier == "Free" && azurerm_kubernetes_cluster.this.default_node_pool[0].only_critical_addons_enabled == false && azurerm_kubernetes_cluster.this.default_node_pool[0].max_pods == 40
    error_message = "An evaluation cluster must be able to run workloads on a single Free tier pool."
  }

  assert {
    condition     = length(azurerm_kubernetes_cluster_node_pool.this) == 0 && keys(output.provider_contract.node_pools) == ["system"] && length(output.provider_contract.node_pools.system.taints) == 0
    error_message = "A single pool must publish only an untainted system pool."
  }

  assert {
    condition     = length(azurerm_role_assignment.cluster_admin) == 2 && azurerm_public_ip.ingress.domain_name_label == "example-eval"
    error_message = "Explicit cluster administrators and DNS labels must replace the defaults."
  }
}

run "container_registry_enabled" {
  command = plan

  variables {
    container_registry = {
      enabled = true
    }
  }

  override_resource {
    target          = azurerm_user_assigned_identity.kubelet
    override_during = plan
    values = {
      id           = "/subscriptions/00000000-0000-0000-0000-000000000003/resourceGroups/example-prod/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example-prod-kubelet"
      client_id    = "00000000-0000-0000-0000-000000000006"
      principal_id = "00000000-0000-0000-0000-000000000007"
    }
  }

  assert {
    condition = (
      azurerm_container_registry.this[0].sku == "Basic" &&
      azurerm_container_registry.this[0].admin_enabled == false &&
      startswith(azurerm_container_registry.this[0].name, "exampleprod") &&
      length(azurerm_container_registry.this[0].name) == 17
    )
    error_message = "The registry must be Basic by default, without admin credentials and with a derived unique name."
  }

  assert {
    condition     = azurerm_role_assignment.kubelet_acr_pull[0].role_definition_name == "AcrPull" && azurerm_role_assignment.kubelet_acr_pull[0].principal_id == "00000000-0000-0000-0000-000000000007"
    error_message = "The kubelet identity must receive AcrPull on the registry."
  }

  assert {
    condition     = output.provider_contract.capabilities.container_registry == true && output.provider_contract.container_registry != null
    error_message = "An enabled registry must appear in the provider contract."
  }
}

run "container_registry_disabled_by_default" {
  command = plan

  assert {
    condition     = length(azurerm_container_registry.this) == 0 && length(azurerm_role_assignment.kubelet_acr_pull) == 0 && output.container_registry == null
    error_message = "The registry must be opt-in."
  }
}

run "reject_invalid_registry_name" {
  command = plan

  variables {
    container_registry = {
      enabled = true
      name    = "not-valid"
    }
  }

  expect_failures = [var.container_registry]
}

run "reject_private_api_endpoint" {
  command = plan

  variables {
    api_endpoint_public_enabled = false
  }

  expect_failures = [var.api_endpoint_public_enabled]
}

run "reject_kubernetes_version_with_prefix" {
  command = plan

  variables {
    kubernetes_version = "v1.36.1"
  }

  expect_failures = [var.kubernetes_version]
}

run "reject_subnet_outside_vnet" {
  command = plan

  variables {
    subnet_cidrs = {
      nodes = "10.43.0.0/22"
    }
  }

  expect_failures = [azurerm_virtual_network.this]
}

run "reject_pod_cidr_overlapping_vnet" {
  command = plan

  variables {
    pod_cidr = "10.42.128.0/17"
  }

  expect_failures = [azurerm_virtual_network.this]
}

run "reject_reserved_pool_name" {
  command = plan

  variables {
    node_pools = {
      system = {
        vm_size = "Standard_D4as_v5"
        size    = 1
      }
    }
  }

  expect_failures = [var.node_pools]
}

run "reject_autoscaling" {
  command = plan

  variables {
    node_pools = {
      worker = {
        vm_size = "Standard_D4as_v5"
        size    = 2
        autoscaling = {
          min_size = 2
          max_size = 4
        }
      }
    }
  }

  expect_failures = [var.node_pools]
}

run "reject_database_pool_without_taint" {
  command = plan

  variables {
    node_pools = {
      database = {
        vm_size = "Standard_D4as_v5"
        size    = 1
        labels = {
          "open-cluster-foundation.io/workload" = "database"
        }
      }
    }
  }

  expect_failures = [var.node_pools]
}
