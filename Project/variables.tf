variable "region" {
  type    = string
  default = "eu-north-1"
}

variable "app_repo_url" {
  description = "Repository with the application and Jenkinsfile"
  type        = string
  default     = "https://github.com/BurglachOK/DevOps.git"
}

variable "app_branch" {
  type    = string
  default = "lesson-8-9"
}

variable "chart_repo_url" {
  description = "Repository with the Helm chart that Argo CD watches"
  type        = string
  default     = "https://github.com/BurglachOK/ArgoCDhw8-9.git"
}

variable "github_user" {
  type    = string
  default = "BurglachOK"
}

variable "github_token" {
  description = "Set with TF_VAR_github_token, never commit it"
  type        = string
  sensitive   = true
}

variable "use_aurora" {
  description = "Create Aurora instead of a single RDS instance (not available on the AWS Free plan :D(written by S.Buriak))"
  type        = bool
  default     = false
}
