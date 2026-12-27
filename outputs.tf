output "cluster_names" {
  description = "GKE cluster name in each region."
  value       = { for region, cluster in google_container_cluster.gke_cluster : region => cluster.name }
}

output "image_repository" {
  description = "Base path for the images pushed to Artifact Registry."
  value       = "${google_artifact_registry_repository.docker_repo.location}-docker.pkg.dev/${var.gcp_project_id}/${google_artifact_registry_repository.docker_repo.repository_id}"
}
