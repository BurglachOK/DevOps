output "state_bucket" {
  value = module.s3_backend.bucket_name
}

output "lock_table" {
  value = module.s3_backend.table_name
}

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "ecr_repository_url" {
  value = module.ecr.repository_url
}

output "eks_cluster_name" {
  value = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "jenkins_admin_password" {
  value     = module.jenkins.admin_password
  sensitive = true
}

output "jenkins_url_command" {
  value = module.jenkins.url_command
}

output "argocd_url_command" {
  value = module.argo_cd.url_command
}

output "argocd_password_command" {
  value = module.argo_cd.password_command
}

output "db_endpoint" {
  value = module.rds.endpoint
}

output "db_secret_arn" {
  value = module.rds.master_secret_arn
}
