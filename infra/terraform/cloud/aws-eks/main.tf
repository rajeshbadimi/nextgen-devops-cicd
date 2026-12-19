terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.80"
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
  # backend "s3" {
  #   bucket         = "my-org-tfstate-aws"
  #   key            = "eks/nextgen-devops/terraform.tfstate"
  #   region         = "us-east-1"
  #   dynamodb_table = "terraform-locks"
  #   encrypt        = true
  # }
}

provider "aws" {
  region = var.aws_region
}

data "aws_eks_cluster_auth" "this" {
  name = module.eks.cluster_name
}

provider "kubernetes" {
  host                   = module.eks.cluster_endpoint
  cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)
  token                  = data.aws_eks_cluster_auth.this.token
}

provider "helm" {
  kubernetes {
    host                   = module.eks.cluster_endpoint
    cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)
    token                  = data.aws_eks_cluster_auth.this.token
  }
}

module "eks" {
  source = "../../modules/aws-eks"

  cluster_name        = var.cluster_name
  environment         = var.environment
  kubernetes_version  = var.kubernetes_version
  availability_zones  = var.availability_zones
  node_instance_types = var.node_instance_types
  node_capacity_type  = var.node_capacity_type
  node_desired_size   = var.node_desired_size
  node_min_size       = var.node_min_size
  node_max_size       = var.node_max_size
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

  depends_on = [module.eks]
}
