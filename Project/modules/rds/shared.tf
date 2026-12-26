# Resources and values used by both RDS and Aurora
locals {
  is_postgres = var.engine == "postgres"
  engine      = var.use_aurora ? (local.is_postgres ? "aurora-postgresql" : "aurora-mysql") : var.engine
  port        = coalesce(var.port, local.is_postgres ? 5432 : 3306)

  instance_class = coalesce(var.instance_class, var.use_aurora ? "db.t4g.medium" : "db.t4g.micro")

  # MySQL has no log_statement or work_mem, so the closest equivalents are used
  default_parameters = local.is_postgres ? {
    max_connections = "100"
    log_statement   = "ddl"
    work_mem        = "4096"
    } : {
    max_connections  = "100"
    slow_query_log   = "1"
    sort_buffer_size = "262144"
  }

  parameters = merge(local.default_parameters, var.parameters)
}

# Finds the exact version and the matching parameter group family
data "aws_rds_engine_version" "this" {
  engine       = local.engine
  version      = var.engine_version
  default_only = var.engine_version == null ? true : null
  latest       = var.engine_version == null ? null : true
}

resource "aws_db_subnet_group" "this" {
  name       = "${var.name}-subnets"
  subnet_ids = var.subnet_ids
  tags       = var.tags
}

resource "aws_security_group" "this" {
  name        = "${var.name}-db-sg"
  description = "Access to the ${var.name} database"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = "${var.name}-db-sg" })
}

resource "aws_vpc_security_group_ingress_rule" "db" {
  count             = length(var.allowed_cidr_blocks)
  security_group_id = aws_security_group.this.id
  cidr_ipv4         = var.allowed_cidr_blocks[count.index]
  from_port         = local.port
  to_port           = local.port
  ip_protocol       = "tcp"
}

# Used by the RDS instance, or by the Aurora cluster instances
resource "aws_db_parameter_group" "this" {
  name_prefix = "${var.name}-db-"
  family      = data.aws_rds_engine_version.this.parameter_group_family
  tags        = var.tags

  dynamic "parameter" {
    for_each = local.parameters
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
