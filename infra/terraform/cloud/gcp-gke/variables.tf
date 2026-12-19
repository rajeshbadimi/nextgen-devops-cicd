variable "project_id" {
  description = "GCP project ID"
  type        = string
}

variable "region" {
  description = "GCP region for GKE"
  type        = string
  default     = "us-central1"
}

variable "cluster_name" {
  description = "GKE cluster name"
  type        = string
  default     = "nextgen-devops-gke"
}

variable "environment" {
  description = "Environment label (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "release_channel" {
  description = "GKE release channel"
  type        = string
  default     = "REGULAR"
}

variable "machine_type" {
  description = "GCE machine type for worker nodes"
  type        = string
  default     = "e2-standard-2"
}

variable "spot_nodes" {
  description = "Enable Spot VMs for lower dev/staging cost"
  type        = bool
  default     = true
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

variable "app_image_tag" {
  description = "Container image tag from GHCR to deploy"
  type        = string
  default     = "latest"
}
