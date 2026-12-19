variable "project_id" {
  description = "GCP project ID where GKE will be provisioned"
  type        = string
}

variable "region" {
  description = "GCP region for the GKE cluster and VPC subnet"
  type        = string
  default     = "us-central1"
}

variable "cluster_name" {
  description = "Name of the GKE cluster"
  type        = string
}

variable "environment" {
  description = "Deployment environment (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "subnet_cidr" {
  description = "Primary IPv4 CIDR for GKE nodes"
  type        = string
  default     = "10.30.0.0/20"
}

variable "pods_cidr" {
  description = "Secondary IPv4 CIDR for GKE pods"
  type        = string
  default     = "10.31.0.0/16"
}

variable "services_cidr" {
  description = "Secondary IPv4 CIDR for GKE services"
  type        = string
  default     = "10.32.0.0/20"
}

variable "master_ipv4_cidr_block" {
  description = "CIDR block for the GKE private control plane (/28)"
  type        = string
  default     = "172.16.0.0/28"
}

variable "release_channel" {
  description = "GKE release channel (RAPID, REGULAR, STABLE)"
  type        = string
  default     = "REGULAR"

  validation {
    condition     = contains(["RAPID", "REGULAR", "STABLE"], var.release_channel)
    error_message = "release_channel must be RAPID, REGULAR, or STABLE."
  }
}

variable "machine_type" {
  description = "Compute Engine machine type for GKE worker nodes"
  type        = string
  default     = "e2-standard-2"
}

variable "spot_nodes" {
  description = "Use Spot VMs to reduce non-production GKE compute cost"
  type        = bool
  default     = false
}

variable "min_node_count" {
  description = "Minimum worker nodes per zone"
  type        = number
  default     = 1
}

variable "max_node_count" {
  description = "Maximum worker nodes per zone"
  type        = number
  default     = 3
}
