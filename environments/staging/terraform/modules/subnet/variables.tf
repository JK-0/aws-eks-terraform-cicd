variable "vpc_name" {
  description = "Name tag for the VPC"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC where subnet will be created"
  type        = string
}

variable "subnet_cidr_block" {
  description = "CIDR block for the subnet"
  type        = string
}

variable "availability_zone" {
  description = "Availability zone where subnet will be created"
  type        = string
}

variable "map_public_ip_on_launch" {
  description = "Specify true to indicate that instances launched into the subnet should be assigned a public IP address"
  type        = bool
}