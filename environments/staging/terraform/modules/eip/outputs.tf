output "eip_public_ip" {
  value = aws_eip.myapp_web_e_ip.public_ip
}
