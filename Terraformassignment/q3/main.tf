provider "aws" {
  region = "us-east-1"
}
resource "aws_iam_user" "admin_user" {
  name = "terraform-admin-user"
}
resource "aws_iam_user_policy_attachment" "admin_access" {
  user       = aws_iam_user.admin_user.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}
resource "aws_iam_user_policy_attachment" "ec2_full_access" {
  user       = aws_iam_user.admin_user.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2FullAccess"
}
