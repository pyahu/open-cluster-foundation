variable "subscription_id" {
  description = "Azure subscription ID. Keep it in the ignored terraform.tfvars."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.subscription_id))
    error_message = "subscription_id must be an Azure subscription ID."
  }
}

variable "location" {
  description = "Azure region name, for example centralindia."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group created for the cluster. Null uses cluster_name."
  type        = string
  default     = null
}

variable "cluster_name" {
  description = "AKS cluster name and naming prefix for Azure resources."
  type        = string
}

variable "kubernetes_version" {
  description = "AKS Kubernetes version with an explicit patch, for example 1.36.1. Check az aks get-versions for the region before planning."
  type        = string
}

variable "sku_tier" {
  description = "AKS control plane tier. Standard adds the uptime SLA; Free suits evaluation."
  type        = string
  default     = "Standard"
}

variable "api_endpoint_public_enabled" {
  description = "Whether the Kubernetes API endpoint is public. Only true is implemented."
  type        = bool
  default     = true
}

variable "api_endpoint_allowed_cidrs" {
  description = "IPv4 CIDRs allowed to reach the Kubernetes API endpoint."
  type        = list(string)
}

variable "ingress_allowed_cidrs" {
  description = "IPv4 CIDRs allowed to reach public load balancers on TCP 80 and 443."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "vnet_cidr" {
  description = "Virtual network CIDR."
  type        = string
  default     = "10.42.0.0/16"
}

variable "subnet_cidrs" {
  description = "Subnet CIDRs inside vnet_cidr."
  type = object({
    nodes = string
  })
  default = {
    nodes = "10.42.0.0/22"
  }
}

variable "pod_cidr" {
  description = "Azure CNI Overlay pod CIDR."
  type        = string
  default     = "10.244.0.0/16"
}

variable "service_cidr" {
  description = "Kubernetes Service CIDR."
  type        = string
  default     = "10.96.0.0/16"
}

variable "system_node_pool" {
  description = "AKS system node pool. See the module README for the fields."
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
  default = {
    vm_size = "Standard_D2as_v5"
    size    = 2
  }
}

variable "node_pools" {
  description = "AKS user node pools keyed by pool name. See the module README for the fields."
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
  default = {
    worker = {
      vm_size = "Standard_D4as_v5"
      size    = 3
      labels = {
        "node-pool" = "worker"
      }
    }
  }
}

variable "cluster_admin_principal_ids" {
  description = "Microsoft Entra object IDs that receive AKS RBAC Cluster Admin. Empty grants the identity running Terraform."
  type        = list(string)
  default     = []
}

variable "node_os_maintenance_window" {
  description = "Weekly window for node image updates."
  type = object({
    day_of_week = optional(string, "Sunday")
    start_time  = optional(string, "02:00")
    duration    = optional(number, 4)
    utc_offset  = optional(string, "+00:00")
  })
  default = {}
}

variable "ingress_dns_label" {
  description = "DNS label of the ingress public IP. Null derives a unique label from the cluster name."
  type        = string
  default     = null
}

variable "container_registry" {
  description = "Optional Azure Container Registry with AcrPull for the kubelet identity."
  type = object({
    enabled = optional(bool, false)
    sku     = optional(string, "Basic")
    name    = optional(string)
  })
  default = {}
}

variable "tags" {
  description = "Tags applied to all Azure resources."
  type        = map(string)
  default = {
    project    = "pyahu"
    managed_by = "terraform"
  }
}
