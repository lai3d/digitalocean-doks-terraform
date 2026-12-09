# One-time bootstrap: the Spaces bucket (S3-compatible) that holds the
# cluster's remote state. This module keeps its own (small) state locally.

resource "random_string" "suffix" {
  length  = 8
  upper   = false
  special = false
}

resource "digitalocean_spaces_bucket" "state" {
  name   = "${var.name_prefix}-${random_string.suffix.result}"
  region = var.region
  acl    = "private"

  versioning {
    enabled = true
  }

  lifecycle {
    prevent_destroy = true
  }
}
