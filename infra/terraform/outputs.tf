output "namespace" {
  description = "Provisioned Kubernetes namespace"
  value       = kubernetes_namespace.app.metadata[0].name
}

output "helm_release_name" {
  description = "Deployed Helm release name"
  value       = helm_release.devops_app.name
}

output "helm_release_revision" {
  description = "Active Helm release revision"
  value       = helm_release.devops_app.version
}
