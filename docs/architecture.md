# Architecture

Two independent Terraform stacks, deployed through two independent GitHub Actions pipelines: a cheap/fast **staging** environment on EC2, and a **production** environment on EKS.

## Staging — EC2, nginx, RDS

```mermaid
flowchart TB
    Internet((Internet))

    subgraph FE_VPC["VPC: frontend"]
        FE_EIP["Elastic IP"]
        FE_EC2["EC2 — nginx + Let's Encrypt\nDocker runtime\nDatadog agent"]
        FE_EIP --> FE_EC2
    end

    subgraph BE_VPC["VPC: backend"]
        BE_EIP["Elastic IP"]
        BE_EC2["EC2 — nginx + Let's Encrypt\nDocker runtime\nDatadog agent"]
        BE_EIP --> BE_EC2
    end

    subgraph Default_VPC["Default VPC"]
        RDS[("RDS Postgres")]
    end

    ECR_FE[["ECR: myapp/frontend"]]
    ECR_BE[["ECR: myapp/backend"]]
    S3[("S3 — Terraform remote state")]
    DD[("Datadog")]

    Internet --> FE_EIP
    Internet --> BE_EIP
    FE_EC2 -. pulls image .-> ECR_FE
    BE_EC2 -. pulls image .-> ECR_BE
    BE_EC2 --> RDS
    FE_EC2 -. logs/APM .-> DD
    BE_EC2 -. logs/APM .-> DD
```

Each server is its own Terraform root composed from shared modules (`vpc`, `subnet`, `internet_gateway`, `route_table`, `security_group`, `key_pair`, `ec2`, `ecr`, `eip`). `terraform apply` is idempotent about the Elastic IP: the pipeline checks whether one already exists (tagged `myapp_frontend_eip` / `myapp_backend_eip`) and re-associates it instead of allocating a new one on every run — so redeploys don't produce a new IP each time.

RDS sits in the AWS default VPC rather than the custom per-server VPCs — a known shortcut from when this was built (see `database/rds.tf`), called out here rather than hidden.

## Production — EKS, Helm, IRSA

```mermaid
flowchart TB
    Internet((Internet)) --> R53["Route 53 (CNAME)"]
    R53 --> NLB["Load Balancer\n(nginx-ingress)"]

    subgraph VPC["VPC (10.0.0.0/16)"]
        direction TB
        IGW["Internet Gateway"]
        NAT["NAT Gateway"]
        subgraph Public["Public subnets x3"]
            NAT
        end
        subgraph Private["Private subnets x3"]
            EKS["EKS control plane"]
            NG["Node group\n(t3.medium, 1-5 nodes)"]
            EKS --- NG
        end
        IGW --> NAT --> Private
    end

    NLB --> Private

    subgraph Helm["Helm releases (via Terraform)"]
        CM["cert-manager\n+ ClusterIssuer (Let's Encrypt)"]
        ING["nginx-ingress-controller"]
        CSI["secrets-store-csi-driver\n+ AWS provider"]
        DD2["datadog agent + cluster agent"]
    end

    NG -. runs .-> Helm

    OIDC["OIDC provider"] --> MIRole["IAM role: myapp-app-eks-managed-identity-role"]
    SA["ServiceAccount: aws-sa-mi\n(namespace: prod)"] -- IRSA --> MIRole
    MIRole --> SM[("Secrets Manager")]
    CSI -. mounts secrets via .-> SA
```

Add-ons managed as `aws_eks_addon` resources: `coredns`, `vpc-cni`, `eks-pod-identity-agent`, `kube-proxy`. IAM is split three ways — a cluster role (control-plane operations), a node-group role (worker permissions + ECR pull), and a federated managed-identity role scoped to one Kubernetes service account via OIDC (IRSA), so no pod carries static AWS credentials.

## CI/CD

Both environments deploy exclusively through manually-triggered (`workflow_dispatch`) GitHub Actions — there is no deploy-on-push. Each run is parameterized (instance type, region, AZ, apply vs. destroy), and the staging pipeline self-bootstraps its own S3 state bucket on first run.

```mermaid
flowchart LR
    Trigger["workflow_dispatch\n(operator picks target + params)"] --> Creds["Configure AWS credentials\n(from GitHub Secrets)"]
    Creds --> Bucket{"S3 state bucket\nexists?"}
    Bucket -- no --> Create["Create + lock down bucket"]
    Bucket -- yes --> Init
    Create --> Init["terraform init\n(-backend-config=...)"]
    Init --> PlanApply["terraform plan / apply\n(scoped to frontend, backend, or EKS module)"]
    PlanApply --> Summary["Job summary:\nLB hostname / DNS instructions"]
```

The production pipeline applies in stages — `module.aws_resources` (VPC/EKS/IAM), then `module.kubernetes` (Helm releases), then the full stack (`ClusterIssuer`) — and destroys in reverse order, since each stage depends on the last.
