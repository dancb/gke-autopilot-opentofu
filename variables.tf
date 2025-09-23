variable "gcp_project_id" {
  type        = string
  description = "El ID único del proyecto de Google Cloud."
  default     = "your-project-id"
}

variable "project_name" {
  type        = string
  description = "El prefijo para nombrar todos los recursos."
  default     = "potential-guacamole"
}