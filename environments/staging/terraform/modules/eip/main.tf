resource "aws_eip" "myapp_web_e_ip" {
  instance = var.instance_id
  domain   = "vpc"
  tags = {
    Name = var.eip_name
  }
}
