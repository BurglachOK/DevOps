variable "namespace" {
  type    = string
  default = "argocd"
}

variable "chart_version" {
  type    = string
  default = "10.20.13"
}

variable "chart_repo_url" {
  type = string
}

variable "app_namespace" {
  type    = string
  default = "django"
}
