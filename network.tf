# Custom-mode VPC with one subnet per region.
resource "google_compute_network" "vpc" {
  name                    = "${var.project_name}-vpc"
  auto_create_subnetworks = false

  depends_on = [google_project_service.compute]
}

resource "google_compute_subnetwork" "subnet" {
  for_each = toset(var.gcp_regions)

  name          = "${var.project_name}-subnet-${each.key}"
  ip_cidr_range = var.subnet_cidrs[each.key]
  region        = each.key
  network       = google_compute_network.vpc.id
}
