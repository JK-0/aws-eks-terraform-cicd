terraform {
  required_version = ">= 1.3.1"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "5.75.0"
    }

    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "2.33.0"
    }

    helm = {
      source  = "hashicorp/helm"
      version = "2.16.1"
    }

  }

  backend "s3" {
    bucket = "prod-terraform-states"

    key    = "terraform.tfstate"
    region = "us-east-1"
  }

}

provider "aws" {
  region = "us-east-1"
}


provider "kubernetes" {
  host                   = module.aws_resources.cluster_endpoint
  cluster_ca_certificate = base64decode(module.aws_resources.cluster_ca_data)
  token                  = module.aws_resources.cluster_auth_token
}

provider "helm" {
  kubernetes {
    host                   = module.aws_resources.cluster_endpoint
    cluster_ca_certificate = base64decode(module.aws_resources.cluster_ca_data)
    token                  = module.aws_resources.cluster_auth_token
  }
}
