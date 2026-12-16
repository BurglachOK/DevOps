variable "aws_region" {
  description = "AWS region for infrastructure resources"
  type        = string
  default     = "eu-north-1"
}

variable "bucket_name" {
  description = "Globally unique name for the Terraform state S3 bucket"
  type        = string
}

variable "table_name" {
  description = "Name of the DynamoDB table for state locking"
  type        = string
  default     = "terraform-locks"
}