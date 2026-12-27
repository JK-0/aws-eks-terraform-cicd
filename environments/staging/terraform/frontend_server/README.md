# Terraform Configuration for a VPC with EC2 Instance

This directory contains Terraform configuration for deploying a VPC with a public EC2 instance running a web server.

## Modules

This configuration utilizes multiple Terraform modules for better organization and reusability. Here's a breakdown of the modules used:

- **vpc**: Creates a Virtual Private Cloud (VPC) with customizable options.
- **subnet**: Creates a public subnet within the VPC.
- **internet_gateway**: Attaches an internet gateway to the VPC for internet access.
- **route_table**: Creates a route table for the subnet to route traffic to the internet gateway.
- **security_group**: Creates a security group for the EC2 instance, defining inbound and outbound traffic rules.
- **key_pair**: Creates an SSH key pair for accessing the EC2 instance.
- **ec2**: Creates an EC2 instance with specified configuration and user data for deploying a web server (e.g., Nginx).
- **ecr**: Creates an Amazon Elastic Container Registry (ECR) repository (optional).
- **eip**: Creates an Elastic IP (EIP) and associates it with the EC2 instance (optional).

## Variables

The configuration relies on several variables defined in a separate `.tfvars` file. These variables allow for customization of the deployment. Refer to the `.tfvars` file for details on each variable.

## Backend

The Terraform state is stored in an S3 bucket configured within the `terraform` block. Ensure you adjust the `TF_BACKEND_BUCKET`, `region`, and other relevant configurations in the `.tfvars` file.

## Usage

1. Ensure you have Terraform installed and configured.
2. Copy this directory to your desired location.
3. Update the `.tfvars` file with your specific configuration values.
4. Run `terraform init` to initialize the Terraform configuration.
5. Run `terraform plan` to preview the changes that will be made.
6. Run `terraform apply` to apply the configuration and create the resources.
