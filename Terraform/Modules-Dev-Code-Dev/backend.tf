terraform {
  backend "s3" {
    bucket = "devops30terraformstate"
    key    = "modules-devopsb30.tfstate"
    region = "us-east-2"
    # dynamodb_table = "devopsb27-terraform-locking"
    # encrypt        = true
  }
}