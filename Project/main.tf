terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 3.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}

provider "aws" {
  region = var.region
}

provider "kubernetes" {
  host                   = module.eks.cluster_endpoint
  cluster_ca_certificate = base64decode(module.eks.cluster_ca)
  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--cluster-name", module.eks.cluster_name, "--region", var.region]
  }
}

provider "helm" {
  kubernetes = {
    host                   = module.eks.cluster_endpoint
    cluster_ca_certificate = base64decode(module.eks.cluster_ca)
    exec = {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args        = ["eks", "get-token", "--cluster-name", module.eks.cluster_name, "--region", var.region]
    }
  }
}

module "s3_backend" {
  source      = "./modules/s3-backend"
  bucket_name = "tfstate-lesson-8-9-burglach"
  table_name  = "terraform-locks-lesson-8-9"
}

module "vpc" {
  source          = "./modules/vpc"
  name            = "lesson-8-9"
  vpc_cidr        = "10.0.0.0/16"
  azs             = ["${var.region}a", "${var.region}b", "${var.region}c"]
  public_subnets  = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnets = ["10.0.4.0/24", "10.0.5.0/24", "10.0.6.0/24"]
}

module "ecr" {
  source = "./modules/ecr"
  name   = "lesson-8-9-django"
}

module "eks" {
  source             = "./modules/eks"
  cluster_name       = "lesson-8-9-eks"
  public_subnet_ids  = module.vpc.public_subnet_ids
  private_subnet_ids = module.vpc.private_subnet_ids
  depends_on         = [module.vpc]
}

module "jenkins" {
  source             = "./modules/jenkins"
  region             = var.region
  ecr_repository_url = module.ecr.repository_url
  ecr_repository_arn = module.ecr.repository_arn
  oidc_provider_arn  = module.eks.oidc_provider_arn
  oidc_provider_url  = module.eks.oidc_provider_url
  app_repo_url       = var.app_repo_url
  app_branch         = var.app_branch
  chart_repo_url     = var.chart_repo_url
  github_user        = var.github_user
  github_token       = var.github_token
  depends_on         = [module.eks, module.vpc]
}

module "argo_cd" {
  source         = "./modules/argo_cd"
  chart_repo_url = var.chart_repo_url
  depends_on     = [module.eks, module.vpc]
}

module "rds" {
  source = "./modules/rds"

  name       = "lesson-10-db"
  use_aurora = var.use_aurora
  engine     = "postgres"

  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.private_subnet_ids
  allowed_cidr_blocks = ["10.0.0.0/16"]
}
