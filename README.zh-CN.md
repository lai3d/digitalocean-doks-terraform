# digitalocean-doks-terraform

[English](README.md) | **简体中文**

[![terraform](https://github.com/lai3d/digitalocean-doks-terraform/actions/workflows/terraform.yml/badge.svg)](https://github.com/lai3d/digitalocean-doks-terraform/actions/workflows/terraform.yml)

用 Terraform 在 DigitalOcean 上创建托管 Kubernetes 集群（**DOKS**）：

- VPC + VPC 原生集群网络（Pod 和 Service 网段可路由）
- DOKS 托管控制面（高可用可选），托管的 **Cilium** 网络插件，支持 NetworkPolicy
- 一个节点池（`s-2vcpu-4gb` × 2），可选**内置自动伸缩**
- 自动应用补丁版本升级，周日维护窗口，升级时先加新节点（surge）
- 可选的控制面防火墙（`api_allowed_cidrs`）和 NFS CSI 插件（RWX 卷）
- `destroy_all_associated_resources`：`terraform destroy` 时一并删除集群创建的负载均衡器和数据卷
- 远程 state 通过 S3 backend 存在 **Spaces** 里

> **状态：** 已用 `terraform validate` 针对 `digitalocean/digitalocean` 2.x 校验通过，但还没有在真实账户上 apply 过。

姊妹仓库：[azure-aks-terraform](https://github.com/lai3d/azure-aks-terraform) (AKS) · [gcp-gke-terraform](https://github.com/lai3d/gcp-gke-terraform) (GKE) · [aws-eks-terraform](https://github.com/lai3d/aws-eks-terraform) (EKS) · [alicloud-ack-terraform](https://github.com/lai3d/alicloud-ack-terraform) (ACK) · [tencentcloud-tke-terraform](https://github.com/lai3d/tencentcloud-tke-terraform) (TKE) · [oci-oke-terraform](https://github.com/lai3d/oci-oke-terraform) (OKE) · [kubeadm-on-aws](https://github.com/lai3d/kubeadm-on-aws) （自建，不用 EKS）。

## 目录结构

```
bootstrap/   # 一次性：存 state 的 Spaces bucket（本地 state）
terraform/   # VPC + DOKS 集群和节点池（state 存在 Spaces）
```

## 前置条件

- [Terraform](https://developer.hashicorp.com/terraform/install) >= 1.10
- [doctl](https://docs.digitalocean.com/reference/doctl/how-to/install/)（`brew install doctl`）和 kubectl
- 一个 DigitalOcean **API token** 和一个 **Spaces access key**（都需要在控制台手动创建）：

  ```bash
  export DIGITALOCEAN_TOKEN=...
  export SPACES_ACCESS_KEY_ID=...        # provider 创建 bucket 用
  export SPACES_SECRET_ACCESS_KEY=...
  export AWS_ACCESS_KEY_ID=$SPACES_ACCESS_KEY_ID        # S3 backend 读写 state 用
  export AWS_SECRET_ACCESS_KEY=$SPACES_SECRET_ACCESS_KEY
  doctl auth init
  ```

## 1. Bootstrap（每个账户一次）

```bash
cd bootstrap
terraform init
terraform apply
terraform output -raw backend_hcl > ../terraform/backend.hcl
```

这个 bucket 是私有的，开启了版本控制，并设置了 `prevent_destroy = true`。bootstrap 自己的 state 保存在本地并被 gitignore，请保留好。

## 2. 集群

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars   # 按需修改
terraform init -backend-config=backend.hcl
terraform plan -out tfplan
terraform apply tfplan

$(terraform output -raw get_credentials_command)
kubectl get nodes
```

## 主要变量

| 变量 | 默认值 | 说明 |
|---|---|---|
| `region` | `sgp1` | 区域（新加坡） |
| `cluster_name` | `demo-doks` | 集群名，也是资源名前缀 |
| `kubernetes_version_prefix` | `""` | 使用该次版本的最新补丁（如 `1.34.`）；空表示最新版本 |
| `ha` | `false` | 高可用控制面（额外收费） |
| `node_size` | `s-2vcpu-4gb` | 节点的 Droplet 规格 |
| `node_count` | `2` | 不开自动伸缩时的节点数 |
| `autoscaling_enabled` | `false` | 内置自动伸缩，在 `node_min_size` 和 `node_max_size` 之间调整 |
| `api_allowed_cidrs` | `[]` | 非空时开启控制面防火墙，只允许这些地址访问 |
| `destroy_all_associated_resources` | `true` | destroy 时一并删除集群创建的负载均衡器和数据卷 |
| `nfs_csi_enabled` | `false` | 托管 NFS CSI 插件，提供 ReadWriteMany 卷 |

## 和其他云不同的地方

- **没有 NAT 网关。** 节点是 Droplet，各自有公网 IP，出站流量直接出去。
- **自动伸缩是内置的。** 节点池上设置 `auto_scale` 就够了，不需要另外安装 Cluster Autoscaler 或 Karpenter（EKS 需要）。
- **没有访问 DigitalOcean API 的 Pod 身份机制。** DigitalOcean 没有 IAM；需要调用 DO API 的工作负载只能用存成 Secret 的 token。
- **销毁更干净。** `destroy_all_associated_resources = true` 时，由 `Service type=LoadBalancer` 和 PVC 创建的负载均衡器和数据卷会随集群一起删除，**包括 PVC 里的数据**。要保留数据卷，设为 `false`。
- **版本会自动变化。** `auto_upgrade` 会应用补丁版本，所以 `version` 放进了 `ignore_changes`。
- **Spaces 上的 state 锁** 使用 S3 backend 的 `use_lockfile`，它依赖 S3 的条件写入。这里还没验证 Spaces 是否支持，避免同时执行多个 apply。

## 费用

默认配置：控制面免费（高可用另收费）+ 2 台 `s-2vcpu-4gb` Droplet + Spaces（最低每月 5 美元）。大约**每天 1.6–2 美元**；通过 Kubernetes 创建的负载均衡器和数据卷另外计费。

## 销毁

```bash
terraform destroy
```

State bucket 会保留下来（`prevent_destroy`）。要删除它：先清空（包括所有版本），把 `prevent_destroy` 改为 `false`，再在 `bootstrap/` 里执行 `terraform destroy`。
