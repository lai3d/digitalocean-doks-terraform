terraform {
  required_version = ">= 1.10.0"

  required_providers {
    digitalocean = {
      source  = "digitalocean/digitalocean"
      version = "~> 2.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

# Credentials: DIGITALOCEAN_TOKEN (API token) and SPACES_ACCESS_KEY_ID /
# SPACES_SECRET_ACCESS_KEY (Spaces access key, needed to create buckets).
provider "digitalocean" {}
