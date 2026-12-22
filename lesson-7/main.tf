terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.80"
    }
  }
}

provider "aws" {
  region = var.region
}

variable "region" {
  type    = string
  default = "eu-north-1"
}

data "aws_caller_identity" "current" {}

module "s3_backend" {
  source      = "./modules/s3-backend"
  bucket_name = "tfstate-lesson-7"
  table_name  = "terraform-locks-lesson-7"
}

module "vpc" {
  source          = "./modules/vpc"
  name            = "lesson-7"
  vpc_cidr        = "10.0.0.0/16"
  azs             = ["${var.region}a", "${var.region}b", "${var.region}c"]
  public_subnets  = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnets = ["10.0.4.0/24", "10.0.5.0/24", "10.0.6.0/24"]
}

module "ecr" {
  source = "./modules/ecr"
  name   = "lesson-7-django"
}

module "eks" {
  source             = "./modules/eks"
  cluster_name       = "lesson-7-eks"
  public_subnet_ids  = module.vpc.public_subnet_ids
  private_subnet_ids = module.vpc.private_subnet_ids
  depends_on         = [module.vpc]
}
