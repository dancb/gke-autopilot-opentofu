variable "gcp_project_id" {
  type        = string
  description = "ID of the Google Cloud project to deploy into."
}

variable "project_name" {
  type        = string
  description = "Prefix for the name of every resource."
  default     = "gke-autopilot"
}

variable "gcp_regions" {
  type        = list(string)
  description = "Regions to deploy a cluster in. Each one needs an entry in subnet_cidrs."
  default     = ["us-central1", "us-east1"]
}

variable "subnet_cidrs" {
  type        = map(string)
  description = "Primary CIDR range of the subnet in each region."
  default = {
    "us-central1" = "10.10.1.0/24"
    "us-east1"    = "10.10.2.0/24"
  }
}

variable "deletion_protection_enabled" {
  type        = bool
  description = "Blocks the deletion of the clusters. Set it to true for anything that is not a lab."
  default     = false
}
