# Single RDS instance (use_aurora = false)
resource "aws_db_instance" "this" {
  count = var.use_aurora ? 0 : 1

  identifier     = var.name
  engine         = local.engine
  engine_version = data.aws_rds_engine_version.this.version_actual
  instance_class = local.instance_class
  multi_az       = var.multi_az

  allocated_storage = var.allocated_storage
  storage_type      = "gp3"
  storage_encrypted = true

  db_name                     = var.db_name
  username                    = var.username
  password                    = var.password
  manage_master_user_password = var.password == null ? true : null
  port                        = local.port

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.this.id]
  parameter_group_name   = aws_db_parameter_group.this.name
  publicly_accessible    = var.publicly_accessible

  backup_retention_period    = var.backup_retention_period
  auto_minor_version_upgrade = false
  skip_final_snapshot        = var.skip_final_snapshot
  final_snapshot_identifier  = var.skip_final_snapshot ? null : "${var.name}-final"
  deletion_protection        = var.deletion_protection

  tags = var.tags
}
