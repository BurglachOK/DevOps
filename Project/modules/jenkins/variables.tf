variable "namespace" {
  type    = string
  default = "jenkins"
}

variable "chart_version" {
  type    = string
  default = "5.15.23"
}

variable "region" { type = string }
variable "ecr_repository_url" { type = string }
variable "ecr_repository_arn" { type = string }
variable "oidc_provider_arn" { type = string }
variable "oidc_provider_url" { type = string }
variable "app_repo_url" { type = string }
variable "app_branch" { type = string }
variable "chart_repo_url" { type = string }
variable "github_user" { type = string }

variable "github_token" {
  type      = string
  sensitive = true
}
