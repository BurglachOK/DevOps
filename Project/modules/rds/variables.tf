variable "name" {
  description = "Name used for the database and all related resources"
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,50}$", var.name))
    error_message = "Use lowercase letters, digits and hyphens, starting with a letter."
  }
}

variable "use_aurora" {
  description = "true creates an Aurora cluster, false creates a single RDS instance"
  type        = bool
  default     = false
}

variable "engine" {
  description = "Database type: postgres or mysql (the Aurora engine is chosen automatically)"
  type        = string
  default     = "postgres"

  validation {
    condition     = contains(["postgres", "mysql"], var.engine)
    error_message = "engine must be \"postgres\" or \"mysql\"."
  }
}

variable "engine_version" {
  description = "Engine version. null uses the AWS default version"
  type        = string
  default     = null
}

variable "instance_class" {
  description = "Instance class. null uses db.t4g.micro (RDS) or db.t4g.medium (Aurora)"
  type        = string
  default     = null
}

variable "multi_az" {
  description = "RDS: standby in a second zone. Aurora: adds a reader instance"
  type        = bool
  default     = false
}

variable "vpc_id" {
  description = "VPC for the database security group"
  type        = string
}

variable "subnet_ids" {
  description = "Subnets for the DB subnet group, in at least two zones"
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "Provide at least two subnets."
  }
}

variable "allowed_cidr_blocks" {
  description = "CIDR blocks allowed to connect to the database"
  type        = list(string)
  default     = []
}

variable "port" {
  description = "Database port. null uses 5432 (postgres) or 3306 (mysql)"
  type        = number
  default     = null
}

variable "db_name" {
  description = "Name of the initial database"
  type        = string
  default     = "appdb"
}

variable "username" {
  description = "Master user name"
  type        = string
  default     = "dbadmin"
}

variable "password" {
  description = "Master password. null lets AWS generate it and store it in Secrets Manager"
  type        = string
  default     = null
  sensitive   = true
}

variable "parameters" {
  description = "Extra or overriding DB parameters, as name = value"
  type        = map(string)
  default     = {}
}

variable "cluster_parameters" {
  description = "Aurora only: cluster-level parameters, as name = value"
  type        = map(string)
  default     = {}
}

variable "allocated_storage" {
  description = "RDS only: storage size in GB"
  type        = number
  default     = 20
}

variable "backup_retention_period" {
  description = "Days to keep automated backups (Free plan allows at most 1)"
  type        = number
  default     = 1
}

variable "publicly_accessible" {
  description = "Whether instances get a public address"
  type        = bool
  default     = false
}

variable "skip_final_snapshot" {
  description = "true deletes the database without a final snapshot"
  type        = bool
  default     = true
}

variable "deletion_protection" {
  description = "Blocks deletion of the database"
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags added to all resources"
  type        = map(string)
  default     = {}
}
