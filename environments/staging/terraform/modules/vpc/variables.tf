variable "vpc_name" {
  description = "Name tag for the VPC"
  type        = string
}

variable "vpc_cidr_block" {
  description = "CIDR block for the VPC"
  type        = string
}

variable "vpc_enable_dns_support" {
  description = "Enable DNS Support for the created VPC"
  type        = bool
}

variable "vpc_enable_dns_hostnames" {
  description = "Enable DNS Hostnames for the created VPC"
  type        = bool
}