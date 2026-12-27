# Remote state in Google Cloud Storage. The bucket is passed at init time:
#   tofu init -backend-config="bucket=<your-state-bucket>"
terraform {
  backend "gcs" {
    prefix = "terraform/state"
  }
}
