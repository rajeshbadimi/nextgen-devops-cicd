locals {
  common_labels = {
    "app.kubernetes.io/part-of"    = "nextgen-devops-cicd"
    "app.kubernetes.io/managed-by" = "opentofu-terraform"
    "environment"                  = var.environment
  }
}

resource "kubernetes_namespace" "app" {
  metadata {
    name   = var.namespace
    labels = merge(local.common_labels, { "pod-security.kubernetes.io/enforce" = "restricted" })
  }
}

resource "kubernetes_resource_quota" "app_quota" {
  metadata {
    name      = "${var.namespace}-quota"
    namespace = kubernetes_namespace.app.metadata[0].name
  }

  spec {
    hard = {
      "limits.cpu"    = var.cpu_quota
      "limits.memory" = var.memory_quota
      "pods"          = "20"
    }
  }
}

resource "helm_release" "devops_app" {
  name        = "devops-app"
  namespace   = kubernetes_namespace.app.metadata[0].name
  chart       = "${path.module}/../../charts/devops-app"
  atomic      = true
  wait        = true
  timeout     = 180
  max_history = 5

  values = [
    file("${path.module}/../../charts/devops-app/values-${var.environment == "prod" ? "prod" : "dev"}.yaml")
  ]

  set {
    name  = "image.repository"
    value = var.image_repository
  }

  set {
    name  = "image.tag"
    value = var.image_tag
  }

  set {
    name  = "replicaCount"
    value = tostring(var.replica_count)
  }
}
