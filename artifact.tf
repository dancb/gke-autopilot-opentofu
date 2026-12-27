data "google_project" "project" {
  project_id = var.gcp_project_id
}

# Docker repository shared by all clusters, in the first region of the list.
resource "google_artifact_registry_repository" "docker_repo" {
  location      = var.gcp_regions[0]
  repository_id = "${var.project_name}-repo"
  description   = "Docker images for the sample application"
  format        = "DOCKER"

  depends_on = [google_project_service.artifactregistry]
}

# GKE Autopilot nodes pull images as the default Compute Engine service account.
# The grant is read-only and scoped to this repository, not to the project.
resource "google_artifact_registry_repository_iam_member" "gke_pull_access" {
  location   = google_artifact_registry_repository.docker_repo.location
  repository = google_artifact_registry_repository.docker_repo.name
  role       = "roles/artifactregistry.reader"
  member     = "serviceAccount:${data.google_project.project.number}-compute@developer.gserviceaccount.com"

  depends_on = [google_project_service.compute]
}
