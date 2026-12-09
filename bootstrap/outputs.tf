output "bucket_name" {
  value = digitalocean_spaces_bucket.state.name
}

output "backend_hcl" {
  description = "Contents for ../terraform/backend.hcl"
  value       = <<-EOT
    bucket    = "${digitalocean_spaces_bucket.state.name}"
    endpoints = { s3 = "https://${var.region}.digitaloceanspaces.com" }
  EOT
}
