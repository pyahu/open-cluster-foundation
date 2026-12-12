variable "subscription_id" {
  description = "Azure subscription ID that receives the state storage account. Keep it in the ignored terraform.tfvars."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.subscription_id))
    error_message = "subscription_id must be an Azure subscription ID."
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

variable "name_prefix" {
  description = "Lowercase alphanumeric prefix for the resource group and storage account names."
  type        = string
  default     = "ocfazure"

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{2,10}$", var.name_prefix))
    error_message = "name_prefix must contain 3-11 lowercase alphanumeric characters and start with a letter."
  }
}

variable "resource_group_name" {
  description = "Optional resource group name for the state account. Null uses <name_prefix>-tfstate."
  type        = string
  default     = null
}

variable "replication_type" {
  description = "Storage account replication. ZRS keeps three copies across availability zones in the region."
  type        = string
  default     = "ZRS"

  validation {
    condition     = contains(["LRS", "ZRS", "GRS", "GZRS"], var.replication_type)
    error_message = "replication_type must be LRS, ZRS, GRS or GZRS."
  }
}

variable "allowed_cidrs" {
  description = "Public IPv4 addresses or CIDRs allowed through the storage firewall, for example the operator workstation. Every other public source is denied."
  type        = list(string)

  validation {
    condition     = length(var.allowed_cidrs) > 0 && alltrue([for cidr in var.allowed_cidrs : can(cidrnetmask(cidr))])
    error_message = "allowed_cidrs must contain at least one valid IPv4 CIDR."
  }
}

variable "state_principal_ids" {
  description = "Microsoft Entra object IDs that receive Storage Blob Data Contributor on the state account. Empty grants the identity running Terraform."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for id in var.state_principal_ids : can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", id))])
    error_message = "state_principal_ids must contain Microsoft Entra object IDs."
  }
}

variable "tags" {
  description = "Tags applied to the bootstrap resources."
  type        = map(string)
  default = {
    project    = "pyahu"
    managed_by = "terraform"
  }
}
