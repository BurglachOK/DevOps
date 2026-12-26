# Aurora cluster with a writer, and a reader when multi_az = true (use_aurora = true)
resource "aws_rds_cluster_parameter_group" "this" {
  count = var.use_aurora ? 1 : 0

  name_prefix = "${var.name}-cluster-"
  family      = data.aws_rds_engine_version.this.parameter_group_family
  tags        = var.tags

  dynamic "parameter" {
    for_each = var.cluster_parameters
    content {
      name         = parameter.key
      value        = parameter.value
      apply_method = "pending-reboot"
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_rds_cluster" "this" {
  count = var.use_aurora ? 1 : 0

  cluster_identifier = var.name
  engine             = local.engine
  engine_version     = data.aws_rds_engine_version.this.version_actual

  database_name               = var.db_name
  master_username             = var.username
  master_password             = var.password
  manage_master_user_password = var.password == null ? true : null
  port                        = local.port

  db_subnet_group_name            = aws_db_subnet_group.this.name
  vpc_security_group_ids          = [aws_security_group.this.id]
  db_cluster_parameter_group_name = aws_rds_cluster_parameter_group.this[0].name

  storage_encrypted         = true
  backup_retention_period   = var.backup_retention_period
  skip_final_snapshot       = var.skip_final_snapshot
  final_snapshot_identifier = var.skip_final_snapshot ? null : "${var.name}-final"
  deletion_protection       = var.deletion_protection

  tags = var.tags
}

resource "aws_rds_cluster_instance" "writer" {
  count = var.use_aurora ? 1 : 0

  identifier                 = "${var.name}-writer"
  cluster_identifier         = aws_rds_cluster.this[0].id
  engine                     = aws_rds_cluster.this[0].engine
  engine_version             = aws_rds_cluster.this[0].engine_version
  instance_class             = local.instance_class
  db_parameter_group_name    = aws_db_parameter_group.this.name
  publicly_accessible        = var.publicly_accessible
  auto_minor_version_upgrade = false
  tags                       = var.tags
}

resource "aws_rds_cluster_instance" "reader" {
  count = var.use_aurora && var.multi_az ? 1 : 0

  identifier                 = "${var.name}-reader"
  cluster_identifier         = aws_rds_cluster.this[0].id
  engine                     = aws_rds_cluster.this[0].engine
  engine_version             = aws_rds_cluster.this[0].engine_version
  instance_class             = local.instance_class
  db_parameter_group_name    = aws_db_parameter_group.this.name
  publicly_accessible        = var.publicly_accessible
  auto_minor_version_upgrade = false
  tags                       = var.tags

  depends_on = [aws_rds_cluster_instance.writer]
}
