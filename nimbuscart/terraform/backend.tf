# Remote state: S3 bucket + DynamoDB lock table.
#
# IMPORTANT: these resources are deliberately NOT created by this state.
# See ../bootstrap/main.tf, which is applied once, by hand, before this
# state is ever initialized. See REPORT.md Task C Q6 for why.
#
# Fill in the bucket/table names below to match what ../bootstrap/ created,
# then run `terraform init` (or use -backend-config flags / a
# backend.hcl file if you prefer not to hardcode them here).
terraform {
  backend "s3" {
    bucket         = "nimbuscart-tfstate-042724764387"
    key            = "nimbuscart/terraform.tfstate"
    region         = "ap-south-1"
    dynamodb_table = "nimbuscart-tf-locks"
    encrypt        = true
  }
}
