output "route_table_id" {
  description = "The ID of the created route table"
  value       = aws_route_table.route_table.id
}

output "subnet_association_id" {
  description = "ID of the subnet association"
  value       = aws_route_table_association.association.id
}
