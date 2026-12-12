variable "resource_group_name" {
  description = "Existing resource group that receives the network, identity, ingress IP and AKS cluster."
  type        = string

  validation {
    condition     = can(regex("^[-A-Za-z0-9._()]{1,89}[-A-Za-z0-9_()]$", var.resource_group_name))
    error_message = "resource_group_name must be a valid Azure resource group name."
  }
}

variable "location" {
  description = "Azure region name, for example centralindia."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9]+$", var.location))
    error_message = "location must be an Azure region name such as centralindia."
  }
}

variable "cluster_name" {
  description = "AKS cluster name and naming prefix for Azure resources."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,40}$", var.cluster_name))
    error_message = "cluster_name must contain 3-41 lowercase alphanumeric or hyphen characters and start with a letter."
  }
}

variable "kubernetes_version" {
  description = "AKS Kubernetes version with an explicit patch, for example 1.36.1. Patch and minor upgrades happen only through a reviewed plan."
  type        = string

  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+$", var.kubernetes_version))
    error_message = "kubernetes_version must look like 1.36.1, without a leading v."
  }
}

variable "sku_tier" {
  description = "AKS control plane tier. Free has no uptime SLA and suits evaluation; Standard adds the SLA."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Free", "Standard", "Premium"], var.sku_tier)
    error_message = "sku_tier must be Free, Standard or Premium."
  }
}

variable "api_endpoint_public_enabled" {
  description = "Whether the Kubernetes API endpoint is public. This module version only implements a public endpoint restricted by api_endpoint_allowed_cidrs."
  type        = bool
  default     = true

  validation {
    condition     = var.api_endpoint_public_enabled
    error_message = "A private AKS API endpoint is not implemented yet; set api_endpoint_public_enabled to true."
  }
}

variable "api_endpoint_allowed_cidrs" {
  description = "IPv4 CIDRs allowed to reach the Kubernetes API endpoint. AKS adds the cluster outbound IP itself."
  type        = list(string)

  validation {
    condition     = length(var.api_endpoint_allowed_cidrs) > 0 && alltrue([for cidr in var.api_endpoint_allowed_cidrs : can(cidrnetmask(cidr))])
    error_message = "api_endpoint_allowed_cidrs must contain at least one valid IPv4 CIDR."
  }
}

variable "ingress_allowed_cidrs" {
  description = "IPv4 CIDRs allowed to reach public load balancers on TCP 80 and 443."
  type        = list(string)

  validation {
    condition     = length(var.ingress_allowed_cidrs) > 0 && alltrue([for cidr in var.ingress_allowed_cidrs : can(cidrnetmask(cidr))])
    error_message = "ingress_allowed_cidrs must contain at least one valid IPv4 CIDR."
  }
}

variable "vnet_cidr" {
  description = "Virtual network CIDR."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.vnet_cidr))
    error_message = "vnet_cidr must be a valid IPv4 CIDR."
  }
}

variable "subnet_cidrs" {
  description = "Subnet CIDRs inside vnet_cidr. Pods use the pod_cidr overlay and do not consume subnet addresses."
  type = object({
    nodes = string
  })

  validation {
    condition     = can(cidrnetmask(var.subnet_cidrs.nodes))
    error_message = "subnet_cidrs.nodes must be a valid IPv4 CIDR."
  }
}

variable "pod_cidr" {
  description = "Azure CNI Overlay pod CIDR. It must not overlap vnet_cidr or service_cidr."
  type        = string
  default     = "10.244.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.pod_cidr))
    error_message = "pod_cidr must be a valid IPv4 CIDR."
  }
}

variable "service_cidr" {
  description = "Kubernetes Service CIDR. It must not overlap vnet_cidr or pod_cidr. The cluster DNS service uses its tenth address."
  type        = string
  default     = "10.96.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.service_cidr))
    error_message = "service_cidr must be a valid IPv4 CIDR."
  }
}

variable "system_node_pool" {
  description = "AKS system node pool. With only_critical_addons true it carries CriticalAddonsOnly=true:NoSchedule and runs only AKS system Pods; set false to let workloads share a single pool."
  type = object({
    vm_size              = string
    size                 = number
    zones                = optional(list(string), ["1", "2", "3"])
    os_disk_size_gb      = optional(number, 128)
    os_disk_type         = optional(string, "Managed")
    max_pods             = optional(number, 50)
    only_critical_addons = optional(bool, true)
    labels               = optional(map(string), {})
  })

  validation {
    condition = (
      var.system_node_pool.size >= 1 &&
      var.system_node_pool.os_disk_size_gb >= 30 &&
      var.system_node_pool.max_pods >= 10 && var.system_node_pool.max_pods <= 250 &&
      contains(["Managed", "Ephemeral"], var.system_node_pool.os_disk_type)
    )
    error_message = "system_node_pool needs size >= 1, os_disk_size_gb >= 30, max_pods from 10 to 250 and os_disk_type Managed or Ephemeral."
  }
}

variable "node_pools" {
  description = "AKS user node pools keyed by pool name. Names follow AKS rules: up to 12 lowercase alphanumeric characters starting with a letter. Labels and taints are applied by AKS at node registration, so they survive scaling and node image upgrades."
  type = map(object({
    vm_size         = string
    size            = number
    zones           = optional(list(string), ["1", "2", "3"])
    os_disk_size_gb = optional(number, 128)
    os_disk_type    = optional(string, "Managed")
    max_pods        = optional(number, 50)
    labels          = optional(map(string), {})
    autoscaling = optional(object({
      min_size = number
      max_size = number
    }))
    taints = optional(list(object({
      key    = string
      value  = string
      effect = string
    })), [])
  }))
  default = {}

  validation {
    condition     = alltrue([for name in keys(var.node_pools) : can(regex("^[a-z][a-z0-9]{0,11}$", name)) && name != "system"])
    error_message = "node_pools keys must contain 1-12 lowercase alphanumeric characters, start with a letter and must not be system."
  }

  validation {
    condition = alltrue([
      for pool in values(var.node_pools) : alltrue([
        for taint in pool.taints : contains(["NoSchedule", "PreferNoSchedule", "NoExecute"], taint.effect)
      ])
    ])
    error_message = "Taint effect must be NoSchedule, PreferNoSchedule or NoExecute."
  }

  validation {
    condition = alltrue([
      for pool in values(var.node_pools) : (
        pool.size >= 1 &&
        pool.os_disk_size_gb >= 30 &&
        pool.max_pods >= 10 && pool.max_pods <= 250 &&
        contains(["Managed", "Ephemeral"], pool.os_disk_type)
      )
    ])
    error_message = "node_pools need size >= 1, os_disk_size_gb >= 30, max_pods from 10 to 250 and os_disk_type Managed or Ephemeral."
  }

  validation {
    condition     = alltrue([for pool in values(var.node_pools) : pool.autoscaling == null])
    error_message = "The AKS cluster autoscaler is not implemented yet; leave autoscaling unset."
  }

  validation {
    condition = !contains(keys(var.node_pools), "database") || try(
      var.node_pools.database.labels["open-cluster-foundation.io/workload"] == "database" &&
      contains(
        [for taint in var.node_pools.database.taints : "${taint.key}=${taint.value}:${taint.effect}"],
        "workload.open-cluster-foundation.io/database=true:NoSchedule",
      ),
      false,
    )
    error_message = "The database node pool must use open-cluster-foundation.io/workload=database and workload.open-cluster-foundation.io/database=true:NoSchedule."
  }
}

variable "cluster_admin_principal_ids" {
  description = "Microsoft Entra object IDs that receive Azure Kubernetes Service RBAC Cluster Admin. Empty grants the identity running Terraform."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for id in var.cluster_admin_principal_ids : can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", id))])
    error_message = "cluster_admin_principal_ids must contain Microsoft Entra object IDs."
  }
}

variable "node_os_maintenance_window" {
  description = "Weekly window in which AKS applies node image updates through the NodeImage channel."
  type = object({
    day_of_week = optional(string, "Sunday")
    start_time  = optional(string, "02:00")
    duration    = optional(number, 4)
    utc_offset  = optional(string, "+00:00")
  })
  default = {}

  validation {
    condition = (
      contains(["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"], var.node_os_maintenance_window.day_of_week) &&
      can(regex("^([01][0-9]|2[0-3]):[0-5][0-9]$", var.node_os_maintenance_window.start_time)) &&
      var.node_os_maintenance_window.duration >= 4 && var.node_os_maintenance_window.duration <= 24 &&
      can(regex("^[+-][01][0-9]:[0-5][0-9]$", var.node_os_maintenance_window.utc_offset))
    )
    error_message = "node_os_maintenance_window needs a weekday, an HH:MM start, a duration from 4 to 24 hours and a +HH:MM offset."
  }
}

variable "ingress_dns_label" {
  description = "DNS label of the ingress public IP, giving <label>.<location>.cloudapp.azure.com. Null derives a unique label from the cluster name."
  type        = string
  default     = null

  validation {
    condition     = var.ingress_dns_label == null || can(regex("^[a-z][a-z0-9-]{1,61}[a-z0-9]$", var.ingress_dns_label))
    error_message = "ingress_dns_label must contain 3-63 lowercase alphanumeric or hyphen characters, start with a letter and not end with a hyphen."
  }
}

variable "tags" {
  description = "Tags applied to all Azure resources created by the module."
  type        = map(string)
}

variable "container_registry" {
  description = "Optional Azure Container Registry. When enabled, the kubelet identity receives AcrPull on it so nodes pull private images without credentials."
  type = object({
    enabled = optional(bool, false)
    sku     = optional(string, "Basic")
    name    = optional(string)
  })
  default = {}

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.container_registry.sku)
    error_message = "container_registry.sku must be Basic, Standard or Premium."
  }

  validation {
    condition     = var.container_registry.name == null || can(regex("^[a-zA-Z0-9]{5,50}$", coalesce(var.container_registry.name, "valid")))
    error_message = "container_registry.name must contain 5-50 alphanumeric characters."
  }
}
