variable "vpc_name" {
  description = "Name of the VPC"
  type        = string
  default     = "myapp-vpc"
}

variable "vpc_cidr_block" {
  description = "CIDR block for the custom VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "subnet_cidr_block" {
  description = "CIDR block for the custom VPC"
  type        = string
  default     = "10.0.0.0/24"
}

variable "map_public_ip_on_launch" {
  description = "Specify true to indicate that instances launched into the subnet should be assigned a public IP address"
  type        = bool
  default     = true
}

variable "vpc_enable_dns_support" {
  description = "Enable DNS Support for the created VPC"
  type        = bool
  default     = true
}

variable "vpc_enable_dns_hostnames" {
  description = "Enable DNS Hostnames for the created VPC"
  type        = bool
  default     = true
}

variable "subnet_id" {
  description = "ID of the subnet to use. Ignored if use_default_vpc is true."
  type        = string
  default     = ""
}

variable "subnet_cidr" {
  description = "CIDR block for the custom subnet"
  type        = string
  default     = "10.0.0.0/24"
}

variable "availability_zone" {
  description = "Availability zone for the subnet"
  type        = string
  default     = "us-east-1a"
}

variable "subnet_name" {
  description = "Name of the subnet"
  type        = string
  default     = "myapp-subnet"
}

variable "create_eip" {
  description = "Flag to determine whether to create the EIP module"
  type        = bool
  default     = false
}

variable "security_group_name" {
  type    = string
  default = "myapp_sg"
}

variable "security_groups" {
  type    = list(string)
  default = ["myapp_sg"]
}

variable "aws_ecr_repository_name" {
  type        = string
  description = "Key pair name"
  default     = "myapp/backend"
}

variable "create_ecr" {
  description = "Flag to determine whether to create the ECR module"
  type        = bool
  default     = false
}

variable "ec2_key_name" {
  type        = string
  description = "Key pair name"
  default     = "backend"
}

variable "ec2_public_key_path" {
  type        = string
  description = "Path to the public key file"
  default     = "./backend_config/backend.pub"
}

variable "ec2_instance_type" {
  type    = string
  default = "t3.micro"
}

variable "ec2_base_ami" {
  type    = string
  default = "ami-04b70fa74e45c3917"
}

variable "instance_name" {
  type    = string
  default = "myapp_backend"
}
variable "region" {
  type    = string
  default = "us-east-1"
}
variable "eip_name" {
  type    = string
  default = "myapp_backend_eip"
}

variable "nginx_conf_path_source" {
  type    = string
  default = "./backend_config/nginx.conf"
}
variable "ssl_certificate_fullchain_source" {
  type    = string
  default = "./backend_config/fullchain.pem"
}
variable "ssl_certificate_key_path_source" {
  type    = string
  default = "./backend_config/privkey.pem"
}

variable "private_key_path" {
  type        = string
  description = "Path to the private key file"
  default     = "./backend_config/backend.pem"
}

variable "options_ssl_nginx_source" {
  type        = string
  description = "Path to the private key file"
  default     = "./backend_config/options-ssl-nginx.conf"
}

variable "ssl_dhparams_source" {
  type        = string
  description = "Path to the private key file"
  default     = "./backend_config/ssl-dhparams.pe"
}

variable "ssl_dhparams_destination" {
  type    = string
  default = "/etc/letsencrypt/ssl-dhparams.pem"

}

variable "options_ssl_nginx_destination" {
  type        = string
  default     = "/etc/letsencrypt/options-ssl-nginx.conf"
  description = "The SSL certificate key content"
}

variable "nginx_conf_path_destination" {
  type        = string
  default     = "/etc/nginx/sites-enabled/back.example.com.conf"
  description = "The NGINX configuration file content"
}

variable "ssl_certificate_fullchain_destination" {
  type        = string
  default     = "/etc/letsencrypt/live/back.example.com/fullchain.pem"
  description = "The SSL certificate content"
}

variable "ssl_certificate_key_path_destination" {
  type        = string
  default     = "/etc/letsencrypt/live/back.example.com/privkey.pem"
  description = "The SSL certificate key content"
}

variable "eip_allocation_id" {
  type    = string
  default = "eipalloc-0d74c0bc19c2aeb14"
}

variable "datadog_host_name" {
  type    = string
  default = "ec2-api"
}

variable "datadog_api_key" {
  type    = string
  default = "1234567890"
}

variable "datadog_nginx_tag" {
  type    = string
  default = "nginx-api"
}