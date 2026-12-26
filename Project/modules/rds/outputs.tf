output "endpoint" {
  description = "Writer host name"
  value       = var.use_aurora ? one(aws_rds_cluster.this[*].endpoint) : one(aws_db_instance.this[*].address)
}

output "reader_endpoint" {
  description = "Aurora read-only host name (null for RDS)"
  value       = one(aws_rds_cluster.this[*].reader_endpoint)
}

output "port" {
  value = local.port
}

output "db_name" {
  value = var.db_name
}

output "engine" {
  value = local.engine
}

output "engine_version" {
  value = data.aws_rds_engine_version.this.version_actual
}

output "security_group_id" {
  value = aws_security_group.this.id
}

output "subnet_group_name" {
  value = aws_db_subnet_group.this.name
}

output "parameter_group_name" {
  value = aws_db_parameter_group.this.name
}

output "master_secret_arn" {
  description = "Secrets Manager secret with the generated password (null if password was given)"
  value = one(concat(
    flatten(aws_db_instance.this[*].master_user_secret[*].secret_arn),
    flatten(aws_rds_cluster.this[*].master_user_secret[*].secret_arn),
  ))
}
