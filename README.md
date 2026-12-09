# digitalocean-doks-terraform

**English** | [简体中文](README.zh-CN.md)

[![terraform](https://github.com/lai3d/digitalocean-doks-terraform/actions/workflows/terraform.yml/badge.svg)](https://github.com/lai3d/digitalocean-doks-terraform/actions/workflows/terraform.yml)

Terraform config for a managed Kubernetes cluster on DigitalOcean (**DOKS**):

- VPC + VPC-native cluster networking (routable pod and service ranges)
- DOKS managed control plane (optional HA), managed **Cilium** CNI with NetworkPolicy
- One node pool (`s-2vcpu-4gb` × 2) with optional **built-in autoscaling**
- Automatic patch upgrades with surge nodes in a Sunday maintenance window
- Optional control plane firewall (`api_allowed_cidrs`) and NFS CSI plugin (RWX volumes)
- `destroy_all_associated_resources`: `terraform destroy` also removes load balancers and volumes the cluster created
- Remote state in **Spaces** through the S3 backend

> **Status:** validated with `terraform validate` against `digitalocean/digitalocean` 2.x, but not yet applied to a live account.

Sibling repos: [azure-aks-terraform](https://github.com/lai3d/azure-aks-terraform) (AKS) · [gcp-gke-terraform](https://github.com/lai3d/gcp-gke-terraform) (GKE) · [aws-eks-terraform](https://github.com/lai3d/aws-eks-terraform) (EKS) · [alicloud-ack-terraform](https://github.com/lai3d/alicloud-ack-terraform) (ACK) · [tencentcloud-tke-terraform](https://github.com/lai3d/tencentcloud-tke-terraform) (TKE) · [oci-oke-terraform](https://github.com/lai3d/oci-oke-terraform) (OKE) · [kubeadm-on-aws](https://github.com/lai3d/kubeadm-on-aws) (self-managed, no EKS).

## Layout

```
bootstrap/   # one-time: Spaces bucket for state (local state)
terraform/   # VPC + DOKS cluster and node pool (state in Spaces)
```

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) >= 1.10
- [doctl](https://docs.digitalocean.com/reference/doctl/how-to/install/) (`brew install doctl`) and kubectl
- A DigitalOcean **API token** and a **Spaces access key** (both created in the control panel — manual):

  ```bash
  export DIGITALOCEAN_TOKEN=...
  export SPACES_ACCESS_KEY_ID=...        # provider: creating the bucket
  export SPACES_SECRET_ACCESS_KEY=...
  export AWS_ACCESS_KEY_ID=$SPACES_ACCESS_KEY_ID        # S3 backend: reading/writing state
  export AWS_SECRET_ACCESS_KEY=$SPACES_SECRET_ACCESS_KEY
  doctl auth init
  ```

## 1. Bootstrap (once per account)

```bash
cd bootstrap
terraform init
terraform apply
terraform output -raw backend_hcl > ../terraform/backend.hcl
```

The bucket is private, versioned and has `prevent_destroy = true`. The bootstrap state is local and git-ignored — keep it.

## 2. Cluster

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars   # adjust as needed
terraform init -backend-config=backend.hcl
terraform plan -out tfplan
terraform apply tfplan

$(terraform output -raw get_credentials_command)
kubectl get nodes
```

## Main variables

| Variable | Default | Description |
|---|---|---|
| `region` | `sgp1` | Region (Singapore) |
| `cluster_name` | `demo-doks` | Cluster name and resource name prefix |
| `kubernetes_version_prefix` | `""` | Latest patch of this minor (e.g. `1.34.`); empty = latest overall |
| `ha` | `false` | HA control plane (extra fee) |
| `node_size` | `s-2vcpu-4gb` | Droplet size for nodes |
| `node_count` | `2` | Node count when autoscaling is off |
| `autoscaling_enabled` | `false` | Built-in autoscaler between `node_min_size` and `node_max_size` |
| `api_allowed_cidrs` | `[]` | Non-empty = control plane firewall allowing only these addresses |
| `destroy_all_associated_resources` | `true` | Destroy also removes the cluster's load balancers and volumes |
| `nfs_csi_enabled` | `false` | Managed NFS CSI plugin for ReadWriteMany |

## Things that differ from the other clouds

- **No NAT gateway.** Nodes are Droplets with their own public IPs; egress goes out directly.
- **Autoscaling is built in.** `auto_scale` on the node pool is enough — no Cluster Autoscaler/Karpenter to install (unlike EKS).
- **No pod identity for DigitalOcean APIs.** There's no IAM; workloads that call the DO API use tokens stored as Secrets.
- **Teardown is cleaner.** With `destroy_all_associated_resources = true`, load balancers and volumes created from `Service type=LoadBalancer` and PVCs are deleted with the cluster — **including PVC data**. Set it to `false` to keep volumes.
- **Version drift is expected.** `auto_upgrade` applies patch releases, so `version` is in `ignore_changes`.
- **State locking on Spaces** uses the S3 backend's `use_lockfile`, which depends on S3 conditional writes. Spaces' support for that hasn't been verified here; avoid concurrent applies.

## Cost

With defaults: free control plane (HA is extra) + 2 × `s-2vcpu-4gb` Droplets + Spaces ($5/month minimum). Roughly **USD 1.6–2/day**; load balancers and volumes you create from Kubernetes add to that.

## Teardown

```bash
terraform destroy
```

The state bucket survives (`prevent_destroy`). To remove it: empty it (all versions), set `prevent_destroy = false`, then `terraform destroy` in `bootstrap/`.
