# Uncomment after the first "terraform apply"
# then run: terraform init -migrate-state

terraform {
    backend "s3" {
    bucket         = "tfstate-lesson-7"
    key            = "lesson-7/terraform.tfstate"
    region         = "eu-north-1"
    dynamodb_table = "terraform-locks-lesson-7"
    encrypt        = true
    }
}
