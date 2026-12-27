# Production — EKS

A VPC + EKS cluster with platform services (cert-manager, nginx-ingress, the AWS Secrets Store CSI driver, Datadog) installed via the Terraform Helm provider, so the entire stack — infra and in-cluster platform — comes up from one `terraform apply`.

## Layout

- `main.tf` — wires together `modules/aws` (VPC + EKS + IAM) and `modules/kubernetes` (Helm releases + namespace/service account), then applies `kubernetes-manifests/clusterissuer.yaml`
- `modules/aws/` — VPC (3 public + 3 private subnets, NAT gateway), EKS cluster + node group, IAM roles (cluster, node group, and an OIDC-federated managed-identity role for IRSA), EKS add-ons
- `modules/kubernetes/` — `cert-manager`, `nginx-ingress-controller`, `secrets-store-csi-driver` (+ AWS provider), `datadog`, the `prod` namespace, and the `aws-sa-mi` service account annotated for IRSA
- `kubernetes-manifests/` — any plain Kubernetes manifests applied alongside the Helm releases (currently the Let's Encrypt `ClusterIssuer`)

## Deploying

```sh
cp terraform.tfvars.example terraform.tfvars   # adjust app_name / node sizing as needed
terraform init
terraform plan -target=module.aws_resources
terraform apply -target=module.aws_resources
terraform plan -target=module.kubernetes
terraform apply -target=module.kubernetes -var="datadog_api_key=<your-datadog-key>"
terraform apply   # applies everything else, including the ClusterIssuer
```

The CI pipeline (`.github/workflows/prod-terraform.yml`) runs these same staged applies, then writes the ingress Load Balancer hostname to the job summary so you can point a DNS `CNAME` at it.

## IRSA

Pods that need AWS access run under the `aws-sa-mi` service account in the `prod` namespace, which is annotated with an IAM role ARN trusted (via the cluster's OIDC provider) only for that specific service account + namespace. No pod holds static AWS credentials; the Secrets Store CSI driver uses this identity to pull from Secrets Manager at mount time.

## Destroying

Destroy order matters — the pipeline tears down in reverse dependency order: the `ClusterIssuer`, then `module.kubernetes`, then `module.aws_resources`.
