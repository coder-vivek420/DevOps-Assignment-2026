# Bootstrap state — run this ONCE, manually, with local state, before
# `terraform init` is ever run in ../terraform.
#
#   cd bootstrap
#   terraform init
#   terraform apply -auto-approve
#
# This creates the S3 bucket + DynamoDB table that ../terraform/backend.tf
# then points at. It intentionally lives in its own tiny local state so
# there's no chicken-and-egg problem (see REPORT.md Task C Q6).
terraform {
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.0" }
  }
  required_version = ">= 1.5.0"
}
variable "region" {
  type    = string
  default = "ap-south-1"
}
variable "state_bucket_name" {
  description = "Must be globally unique"
  type        = string
}
variable "lock_table_name" {
  type    = string
  default = "nimbuscart-tf-locks"
}
provider "aws" {
  region = var.region
}
resource "aws_s3_bucket" "tf_state" {
  bucket = var.state_bucket_name
  lifecycle {
    prevent_destroy = true
  }
}
resource "aws_s3_bucket_versioning" "tf_state" {
  bucket = aws_s3_bucket.tf_state.id
  versioning_configuration {
    status = "Enabled"
  }
}
resource "aws_s3_bucket_server_side_encryption_configuration" "tf_state" {
  bucket = aws_s3_bucket.tf_state.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}
resource "aws_s3_bucket_public_access_block" "tf_state" {
  bucket                  = aws_s3_bucket.tf_state.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
resource "aws_dynamodb_table" "tf_locks" {
  name         = var.lock_table_name
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "LockID"
  attribute {
    name = "LockID"
    type = "S"
  }
}
output "state_bucket_name" {
  value = aws_s3_bucket.tf_state.bucket
}
output "lock_table_name" {
  value = aws_dynamodb_table.tf_locks.name
}
