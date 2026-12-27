# Staging — EC2

A frontend and backend server, each a standalone EC2 instance with nginx + Let's Encrypt in front of a Dockerized app, plus a shared RDS Postgres instance. Built for fast, cheap iteration rather than high availability.

## Layout

- `terraform/frontend_server/`, `terraform/backend_server/` — one Terraform root per server, each composing the shared modules below
- `terraform/database/` — RDS Postgres
- `terraform/modules/` — `vpc`, `subnet`, `internet_gateway`, `route_table`, `security_group`, `key_pair`, `ec2`, `ecr`, `eip`, `aws_eip_association`

## Deploying

```sh
export AWS_PROFILE=<your-profile>
export AWS_REGION=us-east-1

cd terraform/backend_server   # or frontend_server
terraform init \
  -backend-config="bucket=<your-tf-state-bucket>" \
  -backend-config="region=us-east-1" \
  -backend-config="key=backend/tfstate"
terraform plan
terraform apply
```

Each server expects an `*_config/` directory alongside it (`backend_config/`, `frontend_config/`) holding the nginx config and TLS material (`fullchain.pem`, `privkey.pem`, SSH key pair) referenced by `variables.tf`. These are deployment-time secrets — generate your own and never commit them; they are intentionally not part of this repo.

The `ec2` module's `user_data` installs Docker, nginx, certbot, and the Datadog agent, and wires up Nginx access/error log shipping to Datadog.

## Remote state

`create_state_bucket.sh` creates (and locks down) the S3 bucket used for Terraform remote state if it doesn't already exist — the CI pipeline runs the equivalent check automatically on every run.
