# AWS EKS Terraform & CI/CD Infrastructure

[![CI](https://github.com/JK-0/aws-eks-terraform-cicd/actions/workflows/ci.yml/badge.svg)](https://github.com/JK-0/aws-eks-terraform-cicd/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Terraform modules and GitHub Actions pipelines for a two-environment AWS platform: an **EC2-based staging environment** and an **EKS-based production environment**. This repo is the infrastructure-design portion (IaC + CI/CD) of a larger product build — the application code itself is intentionally not included here.

For a deeper dive — full resource breakdown, the CI/CD pipeline stage-by-stage, what kind of projects this shape of architecture fits, a cost estimate, and known trade-offs — see [`docs/architecture.md`](docs/architecture.md).

## Highlights

- **Two environments, two shapes on purpose.** Staging runs on plain EC2 (fast to iterate, cheap to tear down); production runs on EKS (autoscaling node group, managed add-ons, Helm-based platform services). Same cloud, deliberately different blast radius.
- **Modular Terraform.** Each concern (VPC, subnet, security group, key pair, EC2, ECR, EIP, EKS, Kubernetes platform services) is its own module, composed per-environment.
- **IRSA over static credentials.** Pods on EKS assume AWS IAM roles via OIDC federation (`aws_iam_openid_connect_provider` + a role trusted for a specific service account) instead of baking AWS keys into workloads.
- **Automated TLS.** `cert-manager` + a `ClusterIssuer` against Let's Encrypt on prod; `certbot`-issued certs provisioned via Terraform-templated `user_data` on staging EC2 hosts.
- **Secrets via AWS Secrets Manager, not env vars.** The `secrets-store-csi-driver` + AWS provider mounts secrets from Secrets Manager into pods on EKS.
- **Observability wired at both layers.** Datadog agent installed via `user_data` on EC2 (staging) and via the `datadog` Helm chart on EKS (prod) — APM, log collection, and process monitoring in both places.
- **Pipeline-driven, human-gated changes.** Every environment deploys through a `workflow_dispatch` GitHub Actions pipeline — nothing applies on every push. Each run lets the operator pick instance size, region, and AZ, and self-bootstraps its own S3 remote-state bucket if one doesn't exist yet.

## Repository layout

```
.
├── environments/
│   ├── staging/           # EC2 + nginx + RDS Postgres
│   │   └── terraform/
│   │       ├── frontend_server/   # EC2 + nginx + TLS, fronted by an EIP
│   │       ├── backend_server/    # EC2 + nginx + TLS, fronted by an EIP
│   │       ├── database/          # RDS Postgres
│   │       └── modules/           # vpc, subnet, security_group, key_pair, ec2, ecr, eip, ...
│   └── prod/               # EKS cluster + Helm-managed platform services
│       ├── modules/aws/           # VPC, EKS cluster, node group, IAM/IRSA
│       └── modules/kubernetes/    # cert-manager, nginx-ingress, secrets-store-csi-driver, datadog
└── .github/workflows/
    ├── ci.yml                     # terraform fmt + validate on every push/PR
    ├── staging-terraform.yml      # frontend/backend plan·apply·destroy on EC2
    └── prod-terraform.yml         # apply·destroy the EKS stack
```

## Running it yourself

Both environments expect:
- Terraform ≥ 1.9
- An AWS account with permissions matching the resources in `modules/`
- AWS credentials exported locally (`AWS_PROFILE` or `AWS_ACCESS_KEY_ID`/`AWS_SECRET_ACCESS_KEY`), or `AWS_ACCESS_KEY_ID`/`AWS_SECRET_ACCESS_KEY` + `DATADOG_KEY` set as GitHub Actions secrets if deploying through the pipelines

```sh
cd environments/prod
terraform init
terraform plan
terraform apply
```

```sh
cd environments/staging/terraform/backend_server   # or frontend_server
terraform init -backend-config="bucket=<your-state-bucket>" -backend-config="region=<region>" -backend-config="key=backend/tfstate"
terraform plan
terraform apply
```

All real hostnames, SSL material, and AWS config files referenced by these modules (`*_config/` directories, `.pem` files) are deployment-time inputs, not part of this repo — placeholders use `example.com` and generic AMI/instance defaults throughout.

## License

MIT — see [LICENSE](LICENSE).
