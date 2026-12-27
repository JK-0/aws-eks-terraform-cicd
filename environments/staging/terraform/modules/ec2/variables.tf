variable "instance_type" {
  type = string
}

variable "base_ami" {
  type = string
}

variable "subnet_id" {
  type = string
}

variable "security_groups" {
  type = list(string)
}

variable "key_name" {
  type = string
}

variable "availability_zone" {
  description = "The availability zone for launching the EC2 instance"

}
variable "instance_name" {
  description = "The name of the EC2 instance"
}

variable "nginx_conf_path_source" {
  type        = string
  description = "The NGINX configuration file content"
}

variable "ssl_certificate_fullchain_source" {
  type        = string
  description = "The SSL certificate content"
}

variable "ssl_certificate_key_path_source" {
  type        = string
  description = "The SSL certificate key content"
}

variable "private_key_path" {
  type = string
}

variable "options_ssl_nginx_source" {
  type        = string
  description = "The SSL certificate key content"
}

variable "ssl_dhparams_source" {
  type = string
}

variable "ssl_dhparams_destination" {
  type = string
}

variable "options_ssl_nginx_destination" {
  type        = string
  description = "The SSL certificate key content"
}

variable "nginx_conf_path_destination" {
  type        = string
  description = "The NGINX configuration file content"
}

variable "ssl_certificate_fullchain_destination" {
  type        = string
  description = "The SSL certificate content"
}

variable "ssl_certificate_key_path_destination" {
  type        = string
  description = "The SSL certificate key content"
}

variable "datadog_api_key" {
  description = "Datadog API key"
  type        = string
  sensitive   = true
}

variable "datadog_host_name" {
  description = "Datadog Host Name"
  type        = string
  sensitive   = true
}

variable "datadog_nginx_tag" {
  type    = string
  default = "nginx"
}