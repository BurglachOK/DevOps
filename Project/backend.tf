# The bucket must exist before this backend can be used (see README).
terraform {
  backend "s3" {
    bucket         = "tfstate-lesson-8-9-burglach"
    key            = "lesson-8-9/terraform.tfstate"
    region         = "eu-north-1"
    dynamodb_table = "terraform-locks-lesson-8-9"
    encrypt        = true
  }
}
