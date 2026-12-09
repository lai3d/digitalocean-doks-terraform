data "digitalocean_kubernetes_versions" "this" {
  version_prefix = var.kubernetes_version_prefix
}

# Nodes are Droplets in this VPC. Unlike the other clouds there is no NAT
# gateway: every node has its own public IP for egress.
resource "digitalocean_vpc" "this" {
  name     = "${var.cluster_name}-vpc"
  region   = var.region
  ip_range = var.vpc_cidr
}

resource "digitalocean_kubernetes_cluster" "this" {
  name     = var.cluster_name
  region   = var.region
  version  = data.digitalocean_kubernetes_versions.this.latest_version
  vpc_uuid = digitalocean_vpc.this.id
  ha       = var.ha
  tags     = var.tags

  # VPC-native networking: pods and services get routable ranges in the VPC.
  # CNI is DOKS's managed Cilium (NetworkPolicy works out of the box).
  cluster_subnet = var.pod_cidr
  service_subnet = var.service_cidr

  # Patch upgrades in the maintenance window, with surge nodes.
  auto_upgrade  = true
  surge_upgrade = true

  maintenance_policy {
    day        = "sunday"
    start_time = "04:00"
  }

  destroy_all_associated_resources = var.destroy_all_associated_resources

  dynamic "control_plane_firewall" {
    for_each = length(var.api_allowed_cidrs) > 0 ? [1] : []
    content {
      enabled           = true
      allowed_addresses = var.api_allowed_cidrs
    }
  }

  dynamic "nfs_csi_plugin" {
    for_each = var.nfs_csi_enabled ? [1] : []
    content {
      enabled = true
    }
  }

  node_pool {
    name       = "default"
    size       = var.node_size
    auto_scale = var.autoscaling_enabled
    node_count = var.autoscaling_enabled ? null : var.node_count
    min_nodes  = var.autoscaling_enabled ? var.node_min_size : null
    max_nodes  = var.autoscaling_enabled ? var.node_max_size : null
    tags       = var.tags
  }

  lifecycle {
    # auto_upgrade moves the cluster to newer patch releases on its own.
    ignore_changes = [version]
  }
}
