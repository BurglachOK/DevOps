output "state_bucket" {
  description = "S3 bucket for Terraform state"
  value       = module.s3_backend.bucket_name
}

output "lock_table" {
  description = "DynamoDB table for state locking"
  value       = module.s3_backend.table_name
}

output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "ecr_repository_url" {
  description = "ECR repository address"
  value       = module.ecr.repository_url
}

output "eks_cluster_name" {
  description = "EKS cluster name"
  value       = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "EKS API endpoint"
  value       = module.eks.cluster_endpoint
}

output "jenkins_admin_password" {
  description = "Jenkins password for user admin"
  value       = module.jenkins.admin_password
  sensitive   = true
}

output "jenkins_url_command" {
  description = "Opens Jenkins on localhost:8080"
  value       = module.jenkins.url_command
}

output "argocd_url_command" {
  description = "Opens Argo CD on localhost:8081"
  value       = module.argo_cd.url_command
}

output "argocd_password_command" {
  description = "Prints the Argo CD admin password"
  value       = module.argo_cd.password_command
}

output "db_endpoint" {
  description = "Database host name"
  value       = module.rds.endpoint
}

output "grafana_admin_password" {
  description = "Grafana password for user admin"
  value       = module.monitoring.admin_password
  sensitive   = true
}

output "grafana_url_command" {
  description = "Opens Grafana on localhost:3000"
  value       = module.monitoring.url_command
}
