# Terraform Configuration for Web Server with Nginx and SSL

This directory contains Terraform configurations to deploy a web server instance with Nginx and SSL support on AWS.

## Modules

This configuration utilizes multiple Terraform modules for better organization and reusability. Each module is located in the `../modules` directory.

- **vpc**: Creates a VPC with configurable options.
- **subnet**: Creates a public subnet within the VPC.
- **internet_gateway**: Attaches an internet gateway to the VPC for internet access.
- **route_table**: Creates a route table and associates it with the subnet.
- **security_group**: Creates a security group for the web server instance.
- **key_pair**: Creates an SSH key pair for access to the instance.
- **ec2**: Creates an EC2 instance with Nginx installed and configured.
- **ecr (Optional)**: Creates an ECR repository for container images (not used in this configuration).
- **eip (Optional)**: Creates an Elastic IP and associates it with the EC2 instance.

## Variables

The configuration relies on several Terraform variables to customize the deployment. You can define these variables in a separate `.tfvars` file.

- **vpc_name**: Name for the VPC (e.g., `my-webserver-vpc` - default: `true`).
- **vpc_cidr_block**: CIDR block for the VPC (e.g., `10.0.0.0/16`).
- **vpc_enable_dns_support**: Enable DNS support for the VPC (default: `true`).
- **vpc_enable_dns_hostnames**: Enable DNS hostnames for the VPC (default: `true`).
- **subnet_cidr_block**: CIDR block for the public subnet (e.g., `10.0.1.0/24`).
- **availability_zone**: Availability zone for the subnet and instance (e.g., `us-east-1a`).
- **map_public_ip_on_launch (Optional)**: Assign a public IP to the instance on launch (default: `false`).
- **security_group_name**: Name for the security group.
- **ec2_key_name**: Name for the SSH key pair.
- **ec2_public_key_path**: Path to the public key file for the SSH key pair.
- **ec2_instance_type**: Instance type for the web server (e.g., `t2.micro`).
- **ec2_base_ami**: Base AMI ID for the web server instance (e.g., `ami-0123456789abcdef0`).
- **nginx_conf_path_source**: Path to the source Nginx configuration file.
- **ssl_certificate_fullchain_source**: Path to the source SSL certificate fullchain file.
- **ssl_certificate_key_path_source**: Path to the source SSL certificate key file.
- **options_ssl_nginx_source**: Path to the source optional SSL configuration for Nginx.
- abi ng block**
- **ssl_dhparams_source (Optional)**: Path to the source DHParams file for SSL (optional).
- **nginx_conf_path_destination**: Destination path for the Nginx configuration file on the instance.
- **ssl_certificate_fullchain_destination**: Destination path for the SSL certificate fullchain file on the instance.
- **ssl_certificate_key_path_destination**: Destination path for the SSL certificate key file on the instance.
- **options_ssl_nginx_destination**: Destination path for the optional SSL configuration for Nginx on the instance.
- **ssl_dhparams_destination (Optional)**: Destination path for the DHParams file for SSL on the instance (optional).
- **aws_ecr_repository_name (Optional)**: Name for the ECR repository (not used in this configuration).
- **eip_name (Optional)**: Name for the Elastic IP.
- **create_eip (Optional)**: Boolean flag to control the creation of an Elastic IP (default: `false`).
- **TF_BACKEND_BUCKET**: Name of the S3 bucket for Terraform state storage.
- **region**: AWS region for deployment.

## Usage

1. Clone this repository.
2. Define the required variables in a `.tfvars` file.
3. Initialize Terraform: `terraform init`
4. Apply the configuration: `terraform apply`
5. Destroy the resources: `terraform destroy`
