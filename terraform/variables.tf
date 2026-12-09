variable "region" {
  description = "DigitalOcean region."
  type        = string
  default     = "sgp1"
}

variable "cluster_name" {
  description = "DOKS cluster name; also used as a prefix for related resources."
  type        = string
  default     = "demo-doks"
}

variable "kubernetes_version_prefix" {
  description = "Use the latest DOKS patch release of this minor version, e.g. \"1.34.\". Empty = latest version overall."
  type        = string
  default     = ""
}

variable "ha" {
  description = "Highly available control plane (extra monthly fee)."
  type        = bool
  default     = false
}

# ---------------------------------------------------------------- Network
variable "vpc_cidr" {
  description = "VPC IP range (nodes)."
  type        = string
  default     = "10.50.0.0/20"
}

variable "pod_cidr" {
  description = "Pod network; must not overlap the VPC or other VPCs in the account."
  type        = string
  default     = "10.244.0.0/16"
}

variable "service_cidr" {
  description = "Service network; must not overlap the VPC, pod network or other VPCs."
  type        = string
  default     = "10.245.0.0/16"
}

variable "api_allowed_cidrs" {
  description = "If non-empty, enable the control plane firewall and only allow these addresses to reach the API server."
  type        = list(string)
  default     = []
}

# ---------------------------------------------------------------- Nodes
variable "node_size" {
  description = "Droplet size slug for nodes."
  type        = string
  default     = "s-2vcpu-4gb"
}

variable "node_count" {
  description = "Node count when autoscaling is off."
  type        = number
  default     = 2
}

variable "autoscaling_enabled" {
  description = "Use DOKS's built-in cluster autoscaler between node_min_size and node_max_size."
  type        = bool
  default     = false
}

variable "node_min_size" {
  type    = number
  default = 1
}

variable "node_max_size" {
  type    = number
  default = 3
}

# ---------------------------------------------------------------- Lifecycle & add-ons
variable "destroy_all_associated_resources" {
  description = "On destroy, also delete load balancers and volumes created by the cluster (including PVC data)."
  type        = bool
  default     = true
}

variable "nfs_csi_enabled" {
  description = "Enable the managed NFS CSI plugin (ReadWriteMany volumes)."
  type        = bool
  default     = false
}

variable "tags" {
  type    = list(string)
  default = ["terraform"]
}
