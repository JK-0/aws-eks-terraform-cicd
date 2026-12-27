
resource "aws_instance" "myapp_web" {
  ami                         = var.base_ami
  instance_type               = var.instance_type
  associate_public_ip_address = true
  availability_zone           = var.availability_zone
  key_name                    = var.key_name
  security_groups             = var.security_groups
  subnet_id                   = var.subnet_id

  user_data = templatefile("${path.module}/user_data.sh.tpl", {
    datadog_api_key   = var.datadog_api_key
    datadog_host_name = var.datadog_host_name
    datadog_nginx_tag = var.datadog_nginx_tag
  })


  tags = {
    Name = var.instance_name
  }

  # Root block device
  root_block_device {
    volume_size = 30 # Size of the root volume in GB
    volume_type = "gp2"
  }


  provisioner "remote-exec" {
    inline = [
      "sudo mkdir -p /etc/letsencrypt/live/back.example.com/ /etc/nginx/sites-enabled/",
      "sudo mkdir -p /etc/letsencrypt/live/www.chat.example.com/",
      "sudo chown -R ubuntu:ubuntu /etc/letsencrypt/live/back.example.com/",
      "sudo chown -R ubuntu:ubuntu /etc/letsencrypt/live/www.chat.example.com/",
      "sudo chown -R ubuntu:ubuntu /etc/nginx/sites-enabled/",
      "sudo chown -R ubuntu:ubuntu /etc/letsencrypt/",

    ]

    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file(var.private_key_path)
      host        = self.public_ip
    }
  }


  provisioner "file" {
    source      = var.nginx_conf_path_source
    destination = var.nginx_conf_path_destination
    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file(var.private_key_path)
      host        = self.public_ip
    }

  }

  provisioner "file" {
    source      = var.ssl_certificate_fullchain_source
    destination = var.ssl_certificate_fullchain_destination
    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file(var.private_key_path)
      host        = self.public_ip
    }
  }

  provisioner "file" {
    source      = var.ssl_certificate_key_path_source
    destination = var.ssl_certificate_key_path_destination
    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file(var.private_key_path)
      host        = self.public_ip
    }
  }

  # provisioner "file" {
  #   source      = var.options_ssl_nginx_source
  #   destination = var.options_ssl_nginx_destination
  #   connection {
  #     type        = "ssh"
  #     user        = "ubuntu"
  #     private_key = file(var.private_key_path)
  #     host        = self.public_ip
  #   }
  # }

  # provisioner "file" {
  #   source      = var.ssl_dhparams_source
  #   destination = var.ssl_dhparams_destination
  #   connection {
  #     type        = "ssh"
  #     user        = "ubuntu"
  #     private_key = file(var.private_key_path)
  #     host        = self.public_ip
  #   }
  # }
}
