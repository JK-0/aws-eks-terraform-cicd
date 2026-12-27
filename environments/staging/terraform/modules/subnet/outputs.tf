output "subnet_id" {
  description = "The ID of the created subnet"
  value       = aws_subnet.subnet.id
}

output "subnet_cidr_block" {
  description = "The CIDR block of the created subnet"
  value       = aws_subnet.subnet.cidr_block
}

output "subnet_availability_zone" {
  description = "The availability zone of the created subnet"
  value       = aws_subnet.subnet.availability_zone
}
