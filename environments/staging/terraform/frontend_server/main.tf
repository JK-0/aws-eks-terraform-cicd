module "vpc" {
  source                   = "../modules/vpc"
  vpc_name                 = var.vpc_name
  vpc_cidr_block           = var.vpc_cidr_block
  vpc_enable_dns_support   = var.vpc_enable_dns_support
  vpc_enable_dns_hostnames = var.vpc_enable_dns_hostnames
}

module "subnet" {
  source                  = "../modules/subnet"
  vpc_name                = var.vpc_name
  vpc_id                  = module.vpc.vpc_id
  subnet_cidr_block       = var.subnet_cidr_block
  availability_zone       = var.availability_zone
  map_public_ip_on_launch = var.map_public_ip_on_launch
}

module "internet_gateway" {
  source   = "../modules/internet_gateway"
  vpc_name = var.vpc_name
  vpc_id   = module.vpc.vpc_id
}

module "route_table" {
  source     = "../modules/route_table"
  vpc_name   = var.vpc_name
  vpc_id     = module.vpc.vpc_id
  subnet_id  = module.subnet.subnet_id
  gateway_id = module.internet_gateway.internet_gateway_id
}

module "security_group" {
  source              = "../modules/security_group"
  vpc_id              = module.vpc.vpc_id
  security_group_name = var.security_group_name
}

module "key_pair" {
  source          = "../modules/key_pair"
  key_name        = var.ec2_key_name
  public_key_path = var.ec2_public_key_path
}

module "ec2" {
  source                                = "../modules/ec2"
  instance_type                         = var.ec2_instance_type
  base_ami                              = var.ec2_base_ami
  subnet_id                             = module.subnet.subnet_id
  security_groups                       = module.security_group.security_group_ids
  availability_zone                     = var.availability_zone
  instance_name                         = var.instance_name
  key_name                              = module.key_pair.key_name
  private_key_path                      = var.private_key_path
  nginx_conf_path_source                = var.nginx_conf_path_source
  ssl_certificate_fullchain_source      = var.ssl_certificate_fullchain_source
  ssl_certificate_key_path_source       = var.ssl_certificate_key_path_source
  options_ssl_nginx_source              = var.options_ssl_nginx_source
  ssl_dhparams_source                   = var.ssl_dhparams_source
  nginx_conf_path_destination           = var.nginx_conf_path_destination
  ssl_certificate_fullchain_destination = var.ssl_certificate_fullchain_destination
  ssl_certificate_key_path_destination  = var.ssl_certificate_key_path_destination
  options_ssl_nginx_destination         = var.options_ssl_nginx_destination
  ssl_dhparams_destination              = var.ssl_dhparams_destination
  datadog_host_name                     = var.datadog_host_name
  datadog_api_key                       = var.datadog_api_key
  datadog_nginx_tag                     = var.datadog_nginx_tag
}

module "ecr" {
  source                  = "../modules/ecr"
  aws_ecr_repository_name = var.aws_ecr_repository_name
  count                   = var.create_ecr ? 1 : 0

}

module "eip" {
  source      = "../modules/eip"
  eip_name    = var.eip_name
  instance_id = module.ec2.instance_id
  count       = var.create_eip ? 1 : 0
}

module "aws_eip_association" {
  source            = "../modules/aws_eip_association"
  instance_id       = module.ec2.instance_id
  eip_allocation_id = var.eip_allocation_id
  count             = var.create_eip ? 0 : 1
}


terraform {
  backend "s3" {
    bucket = var.TF_BACKEND_BUCKET
    key    = "frontend/tfstate"
    region = var.region
  }
}
