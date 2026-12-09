terraform {
  required_version = ">= 1.10.0"

  required_providers {
    digitalocean = {
      source  = "digitalocean/digitalocean"
      version = "~> 2.0"
    }
  }

  # Remote state in the Spaces bucket created by ../bootstrap, through the
  # S3 backend (Spaces is S3-compatible). bucket / endpoints come from
  # backend.hcl: terraform init -backend-config=backend.hcl
  # Auth: AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY = your Spaces access key.
  backend "s3" {
    key          = "doks/terraform.tfstate"
    region       = "us-east-1" # required by the S3 backend; ignored by Spaces
    use_lockfile = true

    skip_credentials_validation = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
    skip_region_validation      = true
    skip_s3_checksum            = true
  }
}

# Credentials: DIGITALOCEAN_TOKEN.
provider "digitalocean" {}
