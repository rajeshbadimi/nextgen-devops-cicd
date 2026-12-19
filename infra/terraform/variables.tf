variable "environment" {
  description = "Deployment environment name (dev, staging, prod)"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be one of: dev, staging, prod."
  }
}

variable "namespace" {
  description = "Target Kubernetes namespace"
  type        = string
  default     = "devops-app"
}

variable "kubeconfig_path" {
  description = "Path to kubeconfig file"
  type        = string
  default     = "~/.kube/config"
}

variable "kube_context" {
  description = "Kubernetes context (e.g. kind-devops-lab)"
  type        = string
  default     = "kind-devops-lab"
}

variable "image_repository" {
  description = "Container image repository"
  type        = string
  default     = "nextgen-devops-cicd"
}

variable "image_tag" {
  description = "Container image tag to deploy"
  type        = string
  default     = "local"
}

variable "replica_count" {
  description = "Number of application pod replicas"
  type        = number
  default     = 1
}

variable "cpu_quota" {
  description = "Namespace total CPU limit quota"
  type        = string
  default     = "2"
}

variable "memory_quota" {
  description = "Namespace total memory limit quota"
  type        = string
  default     = "2Gi"
}
