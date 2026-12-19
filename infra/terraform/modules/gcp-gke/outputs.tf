output "cluster_name" {
  description = "Provisioned GKE cluster name"
  value       = google_container_cluster.this.name
}

output "cluster_endpoint" {
  description = "GKE Kubernetes API server endpoint"
  value       = "https://${google_container_cluster.this.endpoint}"
}

output "cluster_ca_certificate" {
  description = "Base64-encoded CA certificate for the GKE cluster"
  value       = google_container_cluster.this.master_auth[0].cluster_ca_certificate
}

output "workload_identity_pool" {
  description = "GKE Workload Identity pool for keyless IAM"
  value       = "${var.project_id}.svc.id.goog"
}

output "vpc_name" {
  description = "VPC network provisioned for GKE"
  value       = google_compute_network.gke.name
}
