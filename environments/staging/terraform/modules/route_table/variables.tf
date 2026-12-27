variable "vpc_name" {
  description = "Name tag for the VPC"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC where route table will be created"
  type        = string
}

variable "destination_cidr_block" {
  description = "Destination CIDR block for the route"
  type        = string
  default     = "0.0.0.0/0" # Default to 0.0.0.0/0 for internet access
}

variable "subnet_id" {
  description = "ID of the subnet to associate with the route table"
  type        = string
}

variable "gateway_id" {
  description = "ID of the internet gateway or NAT gateway"
  type        = string
}