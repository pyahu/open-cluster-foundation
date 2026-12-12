output "cluster_id" {
  description = "AKS cluster resource ID."
  value       = azurerm_kubernetes_cluster.this.id
}

output "node_resource_group" {
  description = "Resource group managed by AKS for nodes, disks and load balancers. It is deleted with the cluster."
  value       = azurerm_kubernetes_cluster.this.node_resource_group
}

output "node_pool_ids" {
  description = "AKS node pool resource IDs keyed by pool name, including the system pool."
  value = merge(
    { system = "${azurerm_kubernetes_cluster.this.id}/agentPools/system" },
    { for name, pool in azurerm_kubernetes_cluster_node_pool.this : name => pool.id },
  )
}

output "vnet_id" {
  description = "Virtual network resource ID."
  value       = azurerm_virtual_network.this.id
}

output "subnet_ids" {
  description = "Subnet resource IDs."
  value = {
    nodes = azurerm_subnet.nodes.id
  }
}

output "network_security_group_ids" {
  description = "Network security group resource IDs managed by Terraform."
  value = {
    nodes = azurerm_network_security_group.nodes.id
  }
}

output "control_plane_identity" {
  description = "User-assigned managed identity used by the AKS control plane."
  value = {
    id           = azurerm_user_assigned_identity.control_plane.id
    principal_id = azurerm_user_assigned_identity.control_plane.principal_id
  }
}

output "kubelet_identity" {
  description = "User-assigned managed identity used by kubelet to pull images."
  value = {
    id           = azurerm_user_assigned_identity.kubelet.id
    client_id    = azurerm_user_assigned_identity.kubelet.client_id
    principal_id = azurerm_user_assigned_identity.kubelet.principal_id
  }
}

output "ingress_public_ip" {
  description = "Static public IP reserved for the Envoy Gateway load balancer and its Azure DNS name."
  value = {
    name                = azurerm_public_ip.ingress.name
    resource_group_name = var.resource_group_name
    ip_address          = azurerm_public_ip.ingress.ip_address
    fqdn                = azurerm_public_ip.ingress.fqdn
  }
}

output "ingress_service_annotations" {
  description = "Annotations that bind the Envoy Gateway Service to the reserved ingress public IP."
  value = {
    "service.beta.kubernetes.io/azure-pip-name"                     = azurerm_public_ip.ingress.name
    "service.beta.kubernetes.io/azure-load-balancer-resource-group" = var.resource_group_name
  }
}

output "container_registry" {
  description = "Azure Container Registry created for the cluster, or null when container_registry.enabled is false."
  value = var.container_registry.enabled ? {
    id           = azurerm_container_registry.this[0].id
    name         = azurerm_container_registry.this[0].name
    login_server = azurerm_container_registry.this[0].login_server
  } : null
}

output "kubeconfig" {
  description = "Structured inputs for Azure CLI and kubelogin kubeconfig generation."
  value = {
    cluster_id          = azurerm_kubernetes_cluster.this.id
    cluster_name        = var.cluster_name
    endpoint            = local.kube_endpoint_mode
    region              = var.location
    resource_group_name = var.resource_group_name
    subscription_id     = data.azurerm_client_config.current.subscription_id
  }
}

output "provider_contract" {
  description = "Provider-neutral Open Cluster Foundation contract for composition and conformance tests."
  value = {
    schema_version = "1.1.0"
    provider = {
      name             = "azure"
      terraform_source = "hashicorp/azurerm"
    }
    cluster = {
      id                          = azurerm_kubernetes_cluster.this.id
      name                        = var.cluster_name
      kubernetes_version          = var.kubernetes_version
      api_endpoint_public_enabled = var.api_endpoint_public_enabled
    }
    network = {
      id   = azurerm_virtual_network.this.id
      cidr = var.vnet_cidr
      subnet_ids = {
        nodes = azurerm_subnet.nodes.id
      }
    }
    node_pools = merge(
      {
        system = {
          id          = "${azurerm_kubernetes_cluster.this.id}/agentPools/system"
          size        = var.system_node_pool.size
          labels      = var.system_node_pool.labels
          taints      = local.system_pool_taints
          autoscaling = null
        }
      },
      {
        for name, pool in var.node_pools : name => {
          id          = azurerm_kubernetes_cluster_node_pool.this[name].id
          size        = pool.size
          labels      = pool.labels
          taints      = pool.taints
          autoscaling = pool.autoscaling
        }
      },
    )
    capabilities = {
      bastion               = false
      cluster_autoscaler    = false
      control_plane_logging = false
      network_flow_logging  = false
      container_registry    = var.container_registry.enabled
    }
    kubeconfig = {
      cluster_id          = azurerm_kubernetes_cluster.this.id
      cluster_name        = var.cluster_name
      endpoint            = local.kube_endpoint_mode
      region              = var.location
      resource_group_name = var.resource_group_name
      subscription_id     = data.azurerm_client_config.current.subscription_id
    }
    container_registry = var.container_registry.enabled ? {
      id           = azurerm_container_registry.this[0].id
      login_server = azurerm_container_registry.this[0].login_server
    } : null
  }
}
