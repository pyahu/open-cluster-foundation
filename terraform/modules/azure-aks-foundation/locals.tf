data "azurerm_client_config" "current" {}

locals {
  tags = merge(var.tags, {
    blueprint = "azure-aks-foundation"
    cluster   = var.cluster_name
  })

  kube_endpoint_mode  = var.api_endpoint_public_enabled ? "PUBLIC_ENDPOINT" : "PRIVATE_ENDPOINT"
  node_resource_group = "${var.cluster_name}-nodes"
  dns_service_ip      = cidrhost(var.service_cidr, 10)
  naming_suffix       = substr(sha1("${data.azurerm_client_config.current.subscription_id}/${var.resource_group_name}/${var.cluster_name}"), 0, 6)
  ingress_dns_label   = coalesce(var.ingress_dns_label, "${var.cluster_name}-${local.naming_suffix}")

  cluster_admin_principal_ids = toset(length(var.cluster_admin_principal_ids) > 0 ? var.cluster_admin_principal_ids : [data.azurerm_client_config.current.object_id])

  ipv4_weights = [16777216, 65536, 256, 1]
  cidr_ranges = {
    for name, cidr in {
      vnet    = var.vnet_cidr
      nodes   = var.subnet_cidrs.nodes
      pods    = var.pod_cidr
      service = var.service_cidr
      } : name => {
      first = try(sum([for index, octet in split(".", cidrhost(cidr, 0)) : tonumber(octet) * local.ipv4_weights[index]]), 0)
      last  = try(sum([for index, octet in split(".", cidrhost(cidr, -1)) : tonumber(octet) * local.ipv4_weights[index]]), 0)
    }
  }
  disjoint_pairs = [
    { left = "vnet", right = "pods" },
    { left = "vnet", right = "service" },
    { left = "pods", right = "service" },
  ]

  system_pool_taints = var.system_node_pool.only_critical_addons ? [
    {
      key    = "CriticalAddonsOnly"
      value  = "true"
      effect = "NoSchedule"
    },
  ] : []

  system_pool_labels = merge(
    { "open-cluster-foundation.io/node-pool" = "system" },
    var.system_node_pool.labels,
  )

  node_pool_labels = {
    for name, pool in var.node_pools : name => merge(
      { "open-cluster-foundation.io/node-pool" = name },
      pool.labels,
    )
  }

  node_pool_taints = {
    for name, pool in var.node_pools : name => [
      for taint in pool.taints : "${taint.key}=${taint.value}:${taint.effect}"
    ]
  }
}
