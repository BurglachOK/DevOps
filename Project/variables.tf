variable "region" {
  description = "AWS region"
  type        = string
  default     = "eu-north-1"
}

variable "app_repo_url" {
  description = "Repository with the application and Jenkinsfile"
  type        = string
  default     = "https://github.com/BurglachOK/DevOps.git"
}

variable "app_branch" {
  description = "Branch that Jenkins builds"
  type        = string
  default     = "final_project"
}

variable "chart_repo_url" {
  description = "Repository with the Helm chart that Argo CD watches"
  type        = string
  default     = "https://github.com/BurglachOK/ArgoCDhw8-9.git"
}

variable "github_user" {
  description = "GitHub user that owns the token"
  type        = string
  default     = "BurglachOK"
}

variable "github_token" {
  description = "Set with TF_VAR_github_token, never commit it"
  type        = string
  sensitive   = true
}

variable "use_aurora" {
  description = "Create an Aurora cluster instead of a single RDS instance. Aurora cannot be created on the AWS Free plan."
  type        = bool
  default     = false
}
