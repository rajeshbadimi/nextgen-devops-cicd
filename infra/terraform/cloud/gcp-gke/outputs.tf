output "gke_cluster_name" {
  description = "Provisioned GKE cluster name"
  value       = module.gke.cluster_name
}

output "gke_cluster_endpoint" {
  description = "Provisioned GKE API endpoint"
  value       = module.gke.cluster_endpoint
}

output "configure_kubectl" {
  description = "Command to configure local kubectl against this GKE cluster"
  value       = "gcloud container clusters get-credentials ${module.gke.cluster_name} --region ${var.region} --project ${var.project_id}"
}
