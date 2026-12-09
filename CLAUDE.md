# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

Two Terraform root modules for a managed DOKS (DigitalOcean Kubernetes) cluster, mirroring the sibling repos (`terraform-azure-aks`, `gcp-gke-terraform`, `aws-eks-terraform`, `alicloud-ack-terraform`, `tencentcloud-tke-terraform`). Provider `digitalocean/digitalocean ~> 2.0`. **Not yet applied to a live account.**

- `bootstrap/` — Spaces state bucket (`prevent_destroy`). Needs `DIGITALOCEAN_TOKEN` plus `SPACES_ACCESS_KEY_ID`/`SPACES_SECRET_ACCESS_KEY`. Local state.
- `terraform/` — VPC + `digitalocean_kubernetes_cluster` (node pool inline). `s3` backend pointed at Spaces: static settings (`skip_*`, dummy `region`, `use_lockfile`) in `versions.tf`; `bucket`/`endpoints` in gitignored `terraform/backend.hcl`; auth via `AWS_ACCESS_KEY_ID`/`AWS_SECRET_ACCESS_KEY` set to the Spaces key.

## Commands

```bash
terraform fmt -recursive                                  # CI runs fmt -check -recursive -diff from the repo root
(cd bootstrap && terraform init -backend=false && terraform validate)
(cd terraform && terraform init -backend=false && terraform validate)
```

CI: `fmt` job + `validate` matrix over both directories. Nothing in CI talks to DigitalOcean.

## Architecture notes

- **Everything is one resource.** The default node pool is the cluster's inline `node_pool` block; extra pools would be `digitalocean_kubernetes_node_pool`. Autoscaling is native (`auto_scale`, `min_nodes`, `max_nodes`); `node_count` is only set when autoscaling is off.
- **Version** comes from `data.digitalocean_kubernetes_versions` (`kubernetes_version_prefix`) and is in `ignore_changes` because `auto_upgrade` moves patch releases.
- **Networking:** VPC-native (`cluster_subnet`/`service_subnet`); both must not overlap any VPC in the account. No NAT — Droplets have public IPs. CNI is DOKS-managed Cilium.
- **`destroy_all_associated_resources = true` by default** deletes LBs and volumes (PVC data) on destroy — this is the deliberate fix for the leftover-LB teardown problem seen on other clouds; mention the data-loss trade-off when touching it.
- **Optional blocks** (`control_plane_firewall`, `nfs_csi_plugin`) are `dynamic` so they're absent unless enabled. Check `terraform providers schema -json` for field names before adding more (the cluster resource has many plugin blocks).
- **State locking on Spaces** (`use_lockfile`) relies on S3 conditional writes; unverified on Spaces.

## Conventions

- Docs are English by default with a Simplified Chinese twin (`README.md` ↔ `README.zh-CN.md`, `docs/*.md` ↔ `docs/*.zh-CN.md`), cross-linked by a language switcher on line 3. Update both.
- New user-facing variables go into `terraform/terraform.tfvars.example` and both READMEs' variable tables.
- Repo is public: never commit tokens, Spaces keys, bucket names, `backend.hcl`, state or plan files.
