# The bucket must exist before this backend can be used (see README).
terraform {
  backend "s3" {
    bucket         = "tfstate-final-project-burglach"
    key            = "final-project/terraform.tfstate"
    region         = "eu-north-1"
    dynamodb_table = "terraform-locks-final-project"
    encrypt        = true
  }
}
