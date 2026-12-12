variable "subscription_id" {
  type = string
}

variable "location" {
  type = string
}

variable "cluster_name" {
  type = string
}

variable "kubernetes_version" {
  type = string
}

variable "api_endpoint_allowed_cidrs" {
  type = list(string)
}

variable "ingress_allowed_cidrs" {
  type = list(string)
}

variable "vnet_cidr" {
  type = string
}

variable "subnet_cidrs" {
  type = object({
    nodes = string
  })
}
