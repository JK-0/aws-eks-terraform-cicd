output "security_group_ids" {
  value = [aws_security_group.ec2_sg.id]
}

output "security_group_name" {
  value = aws_security_group.ec2_sg.name
}
