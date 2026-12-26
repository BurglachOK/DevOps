# Tests only the database module: a VPC and a database, without EKS or Jenkins
terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "eu-north-1"
}

variable "use_aurora" {
  type    = bool
  default = false
}

variable "engine" {
  type    = string
  default = "postgres"
}

module "vpc" {
  source          = "../../modules/vpc"
  name            = "db-demo"
  vpc_cidr        = "10.0.0.0/16"
  azs             = ["eu-north-1a", "eu-north-1b", "eu-north-1c"]
  public_subnets  = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnets = ["10.0.4.0/24", "10.0.5.0/24", "10.0.6.0/24"]
}

module "rds" {
  source = "../../modules/rds"

  name       = "db-demo"
  use_aurora = var.use_aurora
  engine     = var.engine

  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.private_subnet_ids
  allowed_cidr_blocks = ["10.0.0.0/16"]
}

output "endpoint" {
  value = module.rds.endpoint
}

output "engine_version" {
  value = module.rds.engine_version
}

output "secret_arn" {
  value = module.rds.master_secret_arn
}
