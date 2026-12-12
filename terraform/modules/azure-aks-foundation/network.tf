resource "azurerm_virtual_network" "this" {
  name                = "${var.cluster_name}-vnet"
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = [var.vnet_cidr]
  tags                = local.tags

  lifecycle {
    precondition {
      condition     = local.cidr_ranges.nodes.first >= local.cidr_ranges.vnet.first && local.cidr_ranges.nodes.last <= local.cidr_ranges.vnet.last
      error_message = "subnet_cidrs.nodes must be fully contained within vnet_cidr."
    }

    precondition {
      condition = alltrue([
        for pair in local.disjoint_pairs :
        local.cidr_ranges[pair.left].last < local.cidr_ranges[pair.right].first ||
        local.cidr_ranges[pair.right].last < local.cidr_ranges[pair.left].first
      ])
      error_message = "vnet_cidr, pod_cidr and service_cidr must not overlap."
    }
  }
}

resource "azurerm_subnet" "nodes" {
  name                            = "nodes"
  resource_group_name             = var.resource_group_name
  virtual_network_name            = azurerm_virtual_network.this.name
  address_prefixes                = [var.subnet_cidrs.nodes]
  default_outbound_access_enabled = false
}

resource "azurerm_public_ip" "ingress" {
  name                = "${var.cluster_name}-ingress"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = var.system_node_pool.zones
  domain_name_label   = local.ingress_dns_label
  tags                = local.tags
}
