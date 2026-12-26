output "endpoint" {
  description = "Writer host name"
  value       = var.use_aurora ? one(aws_rds_cluster.this[*].endpoint) : one(aws_db_instance.this[*].address)
}

output "reader_endpoint" {
  description = "Aurora read-only host name (null for RDS)"
  value       = one(aws_rds_cluster.this[*].reader_endpoint)
}

output "port" {
  description = "Port the database listens on"
  value       = local.port
}

output "db_name" {
  description = "Name of the initial database"
  value       = var.db_name
}

output "engine" {
  description = "Engine in use, for example postgres or aurora-postgresql"
  value       = local.engine
}

output "engine_version" {
  description = "Exact engine version"
  value       = data.aws_rds_engine_version.this.version_actual
}

output "security_group_id" {
  description = "ID of the database security group"
  value       = aws_security_group.this.id
}

output "subnet_group_name" {
  description = "Name of the DB subnet group"
  value       = aws_db_subnet_group.this.name
}

output "parameter_group_name" {
  description = "Name of the DB parameter group"
  value       = aws_db_parameter_group.this.name
}

output "master_secret_arn" {
  description = "Secrets Manager secret with the generated password (null if password was given)"
  value = one(concat(
    flatten(aws_db_instance.this[*].master_user_secret[*].secret_arn),
    flatten(aws_rds_cluster.this[*].master_user_secret[*].secret_arn),
  ))
}
