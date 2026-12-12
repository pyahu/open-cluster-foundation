resource "azurerm_kubernetes_cluster" "this" {
  name                = var.cluster_name
  location            = var.location
  resource_group_name = var.resource_group_name
  dns_prefix          = var.cluster_name
  kubernetes_version  = var.kubernetes_version
  sku_tier            = var.sku_tier
  node_resource_group = local.node_resource_group
  tags                = local.tags

  private_cluster_enabled           = !var.api_endpoint_public_enabled
  local_account_disabled            = true
  role_based_access_control_enabled = true
  run_command_enabled               = false
  azure_policy_enabled              = false
  node_os_upgrade_channel           = "NodeImage"

  api_server_access_profile {
    authorized_ip_ranges = var.api_endpoint_allowed_cidrs
  }

  azure_active_directory_role_based_access_control {
    azure_rbac_enabled = true
    tenant_id          = data.azurerm_client_config.current.tenant_id
  }

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.control_plane.id]
  }

  kubelet_identity {
    client_id                 = azurerm_user_assigned_identity.kubelet.client_id
    object_id                 = azurerm_user_assigned_identity.kubelet.principal_id
    user_assigned_identity_id = azurerm_user_assigned_identity.kubelet.id
  }

  default_node_pool {
    name                         = "system"
    temporary_name_for_rotation  = "systemtmp"
    vm_size                      = var.system_node_pool.vm_size
    node_count                   = var.system_node_pool.size
    zones                        = var.system_node_pool.zones
    max_pods                     = var.system_node_pool.max_pods
    os_disk_size_gb              = var.system_node_pool.os_disk_size_gb
    os_disk_type                 = var.system_node_pool.os_disk_type
    vnet_subnet_id               = azurerm_subnet.nodes.id
    only_critical_addons_enabled = var.system_node_pool.only_critical_addons
    orchestrator_version         = var.kubernetes_version
    node_labels                  = local.system_pool_labels
    tags                         = local.tags

    upgrade_settings {
      max_surge = "1"
    }
  }

  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
    network_data_plane  = "cilium"
    network_policy      = "cilium"
    load_balancer_sku   = "standard"
    outbound_type       = "loadBalancer"
    pod_cidr            = var.pod_cidr
    service_cidr        = var.service_cidr
    dns_service_ip      = local.dns_service_ip
  }

  node_provisioning_profile {
    mode = "Manual"
  }

  maintenance_window_node_os {
    frequency   = "Weekly"
    interval    = 1
    day_of_week = var.node_os_maintenance_window.day_of_week
    start_time  = var.node_os_maintenance_window.start_time
    duration    = var.node_os_maintenance_window.duration
    utc_offset  = var.node_os_maintenance_window.utc_offset
  }

  depends_on = [
    azurerm_role_assignment.control_plane_kubelet_identity,
    azurerm_role_assignment.control_plane_subnet,
    azurerm_role_assignment.control_plane_ingress_ip,
    azurerm_subnet_network_security_group_association.nodes,
  ]
}

resource "azurerm_kubernetes_cluster_node_pool" "this" {
  for_each = var.node_pools

  name                        = each.key
  temporary_name_for_rotation = "${substr(each.key, 0, 9)}tmp"
  kubernetes_cluster_id       = azurerm_kubernetes_cluster.this.id
  mode                        = "User"
  vm_size                     = each.value.vm_size
  node_count                  = each.value.size
  zones                       = each.value.zones
  max_pods                    = each.value.max_pods
  os_disk_size_gb             = each.value.os_disk_size_gb
  os_disk_type                = each.value.os_disk_type
  vnet_subnet_id              = azurerm_subnet.nodes.id
  orchestrator_version        = var.kubernetes_version
  node_labels                 = local.node_pool_labels[each.key]
  node_taints                 = local.node_pool_taints[each.key]
  tags                        = local.tags

  upgrade_settings {
    max_surge = "1"
  }
}
