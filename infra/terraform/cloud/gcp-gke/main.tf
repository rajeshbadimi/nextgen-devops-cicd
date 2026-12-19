terraform {
  required_version = ">= 1.6.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.15"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.17"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.35"
    }
  }

  # Production remote state backend example:
  # backend "gcs" {
  #   bucket = "my-org-tfstate-gcp"
  #   prefix = "gke/nextgen-devops"
  # }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

data "google_client_config" "default" {}

provider "kubernetes" {
  host                   = module.gke.cluster_endpoint
  token                  = data.google_client_config.default.access_token
  cluster_ca_certificate = base64decode(module.gke.cluster_ca_certificate)
}

provider "helm" {
  kubernetes {
    host                   = module.gke.cluster_endpoint
    token                  = data.google_client_config.default.access_token
    cluster_ca_certificate = base64decode(module.gke.cluster_ca_certificate)
  }
}

module "gke" {
  source = "../../modules/gcp-gke"

  project_id      = var.project_id
  region          = var.region
  cluster_name    = var.cluster_name
  environment     = var.environment
  release_channel = var.release_channel
  machine_type    = var.machine_type
  spot_nodes      = var.spot_nodes
  min_node_count  = var.min_node_count
  max_node_count  = var.max_node_count
}

resource "helm_release" "devops_app" {
  name             = "devops-app"
  namespace        = "devops-app"
  create_namespace = true
  chart            = "${path.module}/../../../../charts/devops-app"
  atomic           = true
  wait             = true
  timeout          = 300

  values = [
    file("${path.module}/../../../../charts/devops-app/values-prod.yaml")
  ]

  set {
    name  = "image.tag"
    value = var.app_image_tag
  }

  depends_on = [module.gke]
}
