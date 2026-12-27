# One GKE Autopilot cluster per region, all in the same VPC.
resource "google_container_cluster" "gke_cluster" {
  for_each = toset(var.gcp_regions)

  name     = "${var.project_name}-cluster-${each.key}"
  location = each.key

  enable_autopilot    = true
  deletion_protection = var.deletion_protection_enabled

  network    = google_compute_network.vpc.id
  subnetwork = google_compute_subnetwork.subnet[each.key].id

  depends_on = [google_project_service.container]
}
