# Architecture

Two independent Terraform stacks, deployed through two independent GitHub Actions pipelines: a cheap/fast **staging** environment on EC2, and a **production** environment on EKS. This document covers both in detail, the CI/CD model that deploys them, who this kind of setup tends to fit, and a rough cost breakdown.

- [Staging — EC2, nginx, RDS](#staging--ec2-nginx-rds)
- [Production — EKS, Helm, IRSA](#production--eks-helm-irsa)
- [CI/CD](#cicd)
- [Who this architecture fits](#who-this-architecture-fits)
- [Cost](#cost)
- [Known trade-offs](#known-trade-offs)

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

### What's provisioned, and why

| Component | Terraform module | Purpose |
|---|---|---|
| VPC + public subnet + IGW + route table | `vpc`, `subnet`, `internet_gateway`, `route_table` | One small custom VPC per server — frontend and backend are network-isolated from each other, each with just enough to reach the internet |
| Security group | `security_group` | Per-server inbound rules (HTTP/HTTPS/SSH only) |
| SSH key pair | `key_pair` | Imports an existing public key rather than generating/storing a private key in state |
| EC2 instance | `ec2` | Runs `user_data` that installs Docker, nginx, certbot, and the Datadog agent in one boot-time script — no golden AMI to maintain |
| Elastic IP | `eip` / `aws_eip_association` | Stable public IP so DNS doesn't have to change across redeploys; the pipeline checks for an existing tagged EIP before allocating a new one |
| ECR repository | `ecr` | Optional per-server image registry, created only if it doesn't already exist (`create_ecr` is computed by the pipeline, not hardcoded) |
| RDS Postgres | `database/rds.tf` (`terraform-aws-modules/rds/aws`) | Shared Postgres instance for the backend, in the account's default VPC |

Each server (`frontend_server/`, `backend_server/`) is its own Terraform root — same modules, instantiated twice with different variables. That duplication is deliberate: frontend and backend fail, redeploy, and scale independently.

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

### What's provisioned, and why

| Component | Terraform module | Purpose |
|---|---|---|
| VPC, 3 public + 3 private subnets, IGW, NAT gateway | `modules/aws/vpc.tf` | Nodes run in private subnets with no direct inbound path; outbound internet (for pulling images, hitting AWS APIs) goes through the NAT gateway |
| EKS cluster + node group | `modules/aws/eks.tf` | Managed control plane; a single autoscaling node group (1-5 × `t3.medium`, configurable via `terraform.tfvars`) |
| EKS add-ons | `modules/aws/eks.tf` | `coredns`, `vpc-cni`, `eks-pod-identity-agent`, `kube-proxy` — the baseline add-ons AWS recommends managing explicitly rather than relying on cluster defaults |
| 3 IAM roles | `modules/aws/eks.tf` | Split by blast radius: a **cluster role** (control-plane operations), a **node-group role** (worker bootstrap + ECR pull), and a **federated managed-identity role** scoped to one Kubernetes service account via OIDC |
| cert-manager + `ClusterIssuer` | `modules/kubernetes/kubernetes-deploy.tf`, `kubernetes-manifests/clusterissuer.yaml` | Automatic TLS issuance/renewal against Let's Encrypt, driven by Kubernetes `Ingress` resources |
| nginx-ingress-controller | `modules/kubernetes/kubernetes-deploy.tf` | Single entry point for HTTP(S) traffic into the cluster, provisioning a cloud load balancer |
| secrets-store-csi-driver + AWS provider | `modules/kubernetes/kubernetes-deploy.tf` | Mounts AWS Secrets Manager secrets into pods as files/env, instead of storing them in Kubernetes `Secret` objects or environment variables baked into manifests |
| Datadog (agent + cluster agent) | `modules/kubernetes/kubernetes-deploy.tf` | APM, logs, process, and `kube-state-metrics` collection cluster-wide |
| `prod` namespace + `aws-sa-mi` service account | `modules/kubernetes/kubernetes-deploy.tf` | The one identity workloads assume to reach AWS services — see IRSA below |

### IRSA (IAM Roles for Service Accounts)

The cluster has an OIDC identity provider registered with IAM. One IAM role (`myapp-app-eks-managed-identity-role`) trusts that provider *only* for requests claiming to be the `aws-sa-mi` service account in the `prod` namespace (`sts:AssumeRoleWithWebIdentity` with a `StringEquals` condition on `sub` and `aud`). Any pod running as that service account can transparently assume the role — no access keys stored anywhere, no key rotation to manage, and the blast radius of a compromised pod is scoped to exactly what that one role can do (currently: read from Secrets Manager).

## CI/CD

Both environments deploy exclusively through manually-triggered (`workflow_dispatch`) GitHub Actions workflows — nothing applies on every push to `main`. A separate, always-on **CI** workflow (`.github/workflows/ci.yml`) runs `terraform fmt -check` and `terraform validate` on every push and pull request, so a broken module is caught before anyone reaches for the deploy workflows.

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

**`staging-terraform.yml`** — one workflow, six choices (`frontend-plan|apply|destroy`, `backend-plan|apply|destroy`). The operator also picks the AWS region, availability zone, and EC2 instance type per run — sizing is a deploy-time decision, not something baked into the repo. The first job checks whether a state bucket matching `myapp-tf-state-staging-<region>*` exists and creates one (versioned-off, public-access-blocked) if not; the second job configures Terraform's backend against whatever bucket it found, syncs nginx/TLS config down from S3, and runs the requested plan/apply/destroy. `apply` additionally checks for an existing tagged Elastic IP and ECR repo so re-running the same workflow doesn't allocate duplicate resources.

**`prod-terraform.yml`** — two choices (`apply`, `destroy`), and the dependency order is explicit rather than left to Terraform's graph alone: `apply` plans and applies `module.aws_resources` (network + EKS) first, then `module.kubernetes` (Helm releases), then a final full apply that picks up the `ClusterIssuer` manifest. `destroy` reverses that order — Kubernetes-level resources first, then the EKS/VPC layer — because destroying the cluster out from under the Helm releases would just leave orphaned cloud load balancers behind. On a successful `apply`, the job summary prints the ingress load balancer's hostname and a short DNS/Route 53 cheat-sheet, since that's the one manual step left after the pipeline finishes.

**Secrets model**: both workflows pull `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` / `DATADOG_KEY` from GitHub Actions secrets by default, but the staging workflow also accepts access/secret key as *workflow inputs* for one-off runs under a different identity — useful for a contractor or CI service account with narrower permissions than the default.

## Who this architecture fits

This isn't a reference architecture for a specific framework — it's a shape that shows up repeatedly for small-to-mid teams that have outgrown "one server" but don't want to commit to a platform team yet:

- **Early-stage SaaS / startups**, where staging needs to be disposable and cheap (spin up, demo, tear down) but production needs to survive a traffic spike without someone SSHing in at 2am.
- **Agencies and consultancies** standing up a repeatable environment per client — the module layout here is deliberately boring and copy-pasteable rather than clever, so a new environment is "copy a folder, change the `.tfvars`," not a rewrite.
- **Teams migrating from a single VM to containers/Kubernetes**, where staging-on-EC2 is the "what we have today" environment and prod-on-EKS is the "where we're going" environment, running side by side during the transition instead of a risky big-bang cutover.
- **Regulated or change-controlled environments** where "deploy on every push to main" isn't acceptable — `workflow_dispatch` means a human explicitly chose to run this, with a visible audit trail of who, what, and with which parameters, in the Actions history.
- **API backend + separate web frontend** products, where frontend and backend genuinely have different scaling, release cadence, and blast-radius needs — hence two servers / two Terraform roots in staging rather than one combined box.

## Cost

These are **illustrative, point-in-time estimates** for `us-east-1`, on-demand pricing, assuming low-to-moderate traffic — not a quote. Actual cost depends on instance sizes chosen at deploy time, data transfer, log volume, and AWS's current pricing. Run these configurations through the [AWS Pricing Calculator](https://calculator.aws/) before budgeting a real deployment.

### Staging (per month, defaults: 2× `t3.micro` EC2, `db.t3.micro` RDS)

| Resource | Assumption | Approx. cost |
|---|---|---|
| EC2 × 2 (frontend + backend) | `t3.micro`, on-demand, 24/7 | ~$15 |
| RDS Postgres | `db.t3.micro`, single-AZ, 20 GB gp2 | ~$15 |
| Elastic IP × 2 | attached to a running instance (free) | $0 |
| S3 (Terraform state) | a few MB, low request volume | <$1 |
| ECR | low image storage, free-tier eligible | <$1 |
| Data transfer | light traffic | ~$5-10 |
| **Total** | | **~$35-45/mo** |

Bumping either EC2 instance up to `t3.small`/`t3.medium` for real workloads roughly doubles the compute line.

### Production (per month, defaults: EKS + 3× `t3.medium` nodes)

| Resource | Assumption | Approx. cost |
|---|---|---|
| EKS control plane | flat fee | ~$73 |
| Node group | 3× `t3.medium`, on-demand, 24/7 (autoscales 1-5) | ~$90 (scales to ~$150 at 5 nodes) |
| NAT Gateway | 1 gateway, moderate data processing | ~$35-45 |
| Load balancer (nginx-ingress) | 1 NLB/ALB, moderate traffic | ~$20-25 |
| EBS (node root volumes) | 30 GB gp3 × 3 nodes | ~$7 |
| Secrets Manager | a handful of secrets | ~$2-5 |
| Data transfer | moderate traffic | ~$10-20+ |
| **Total** | | **~$240-320/mo baseline**, more under load or at max node count |

Datadog is billed separately as a SaaS subscription (roughly per-host, per-month) and isn't included above — check current Datadog pricing for your plan tier.

The gap between the two environments is the point: staging should be cheap enough to leave running indefinitely and tear down without a second thought, while production's cost is the price of an autoscaling, self-healing control plane you're not operating yourself.

## Known trade-offs

Called out here rather than glossed over, since a honest architecture doc is more useful than a flattering one:

- **RDS security group allows `0.0.0.0/0` on port 5432.** Workable for a staging database behind IAM-gated access patterns, but the group should be scoped to the VPC/app layer before this pattern reaches production data.
- **RDS and the custom per-server VPCs are separate.** The database module currently targets the AWS account's *default* VPC rather than a VPC peered to the frontend/backend VPCs — noted in the source as "using the default VPC for now."
- **Single-AZ RDS, no Multi-AZ failover.** Fine for staging; production-grade usage would want Multi-AZ or a managed read replica.
- **Node group is single-AZ-spanning but single-nodegroup.** No separate nodegroup for stateful/critical workloads vs. general compute.
- **Production's S3 backend bucket name is a literal in `terraform.tf`,** rather than parameterized like staging's — fine for a single long-lived environment, less convenient if you ever need a second prod-like environment.
