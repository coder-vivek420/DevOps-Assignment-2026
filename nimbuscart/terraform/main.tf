terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  required_version = ">= 1.5.0"
}
provider "aws" {
  region = var.region
}
# DATA SOURCES
data "aws_availability_zones" "available" {
  state = "available"
}
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}
data "aws_caller_identity" "current" {}
# LOCALS
locals {
  az_a = data.aws_availability_zones.available.names[0]
  az_b = data.aws_availability_zones.available.names[1]
  # Fixed private IP for app EC2
  app_private_ip = cidrhost(var.app_private_subnet_cidr, 10)
}
# VPC-A: APP VPC
resource "aws_vpc" "app_vpc" {
  cidr_block           = var.app_vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true
  tags = {
    Name = "${var.project}-app-vpc"
  }
}
# PUBLIC SUBNET
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.app_vpc.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = local.az_a
  map_public_ip_on_launch = true
  tags = {
    Name = "${var.project}-public"
  }
}
# PRIVATE APP SUBNET
resource "aws_subnet" "app_private" {
  vpc_id            = aws_vpc.app_vpc.id
  cidr_block        = var.app_private_subnet_cidr
  availability_zone = local.az_a
  tags = {
    Name = "${var.project}-app-private"
  }
}
# INTERNET GATEWAY
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.app_vpc.id
  tags = {
    Name = "${var.project}-igw"
  }
}
# NAT GATEWAY
resource "aws_eip" "nat" {
  domain = "vpc"
  tags = {
    Name = "${var.project}-nat-eip"
  }
}
resource "aws_nat_gateway" "nat" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public.id
  tags = {
    Name = "${var.project}-nat"
  }
  depends_on = [
    aws_internet_gateway.igw
  ]
}
# PUBLIC ROUTE TABLE
resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.app_vpc.id
  tags = {
    Name = "${var.project}-public-rt"
  }
}
resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public_rt.id
}
# PRIVATE APP ROUTE TABLE
resource "aws_route_table" "app_private_rt" {
  vpc_id = aws_vpc.app_vpc.id
  tags = {
    Name = "${var.project}-app-private-rt"
  }
}
resource "aws_route_table_association" "app_private" {
  subnet_id      = aws_subnet.app_private.id
  route_table_id = aws_route_table.app_private_rt.id
}
# VPC-B: DATA VPC
resource "aws_vpc" "data_vpc" {
  cidr_block           = var.data_vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true
  tags = {
    Name = "${var.project}-data-vpc"
  }
}
# DATABASE SUBNET A
resource "aws_subnet" "db_a" {
  vpc_id            = aws_vpc.data_vpc.id
  cidr_block        = var.db_subnet_cidrs[0]
  availability_zone = local.az_a
  tags = {
    Name = "${var.project}-db-a"
  }
}
# DATABASE SUBNET B
resource "aws_subnet" "db_b" {
  vpc_id            = aws_vpc.data_vpc.id
  cidr_block        = var.db_subnet_cidrs[1]
  availability_zone = local.az_b
  tags = {
    Name = "${var.project}-db-b"
  }
}
# DATA VPC ROUTE TABLE
resource "aws_route_table" "data_rt" {
  vpc_id = aws_vpc.data_vpc.id
  tags = {
    Name = "${var.project}-data-rt"
  }
}
resource "aws_route_table_association" "db_a" {
  subnet_id      = aws_subnet.db_a.id
  route_table_id = aws_route_table.data_rt.id
}
resource "aws_route_table_association" "db_b" {
  subnet_id      = aws_subnet.db_b.id
  route_table_id = aws_route_table.data_rt.id
}
# VPC PEERING
resource "aws_vpc_peering_connection" "app_to_data" {
  vpc_id      = aws_vpc.app_vpc.id
  peer_vpc_id = aws_vpc.data_vpc.id
  auto_accept = true
  tags = {
    Name = "${var.project}-app-to-data-peering"
  }
}
# APP VPC -> DATA VPC ROUTE
resource "aws_route" "app_private_to_data" {
  route_table_id            = aws_route_table.app_private_rt.id
  destination_cidr_block    = var.data_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.app_to_data.id
}
# DATA VPC -> APP VPC ROUTE
resource "aws_route" "data_to_app_private" {
  route_table_id            = aws_route_table.data_rt.id
  destination_cidr_block    = var.app_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.app_to_data.id
}
# SECURITY GROUP: WEB
resource "aws_security_group" "web_sg" {
  name        = "${var.project}-web-sg"
  description = "Allow HTTP/HTTPS from anywhere, SSH from my IP only"
  vpc_id      = aws_vpc.app_vpc.id
  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    description = "HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    description = "SSH from my IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.my_ip]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = {
    Name = "${var.project}-web-sg"
  }
}
# SECURITY GROUP: APP
resource "aws_security_group" "app_sg" {
  name        = "${var.project}-app-sg"
  description = "Allow app port from web tier only - no SSH ingress"
  vpc_id      = aws_vpc.app_vpc.id
  ingress {
    description     = "App port from web tier"
    from_port       = var.app_port
    to_port         = var.app_port
    protocol        = "tcp"
    security_groups = [aws_security_group.web_sg.id]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = {
    Name = "${var.project}-app-sg"
  }
}
# SECURITY GROUP: DATABASE
resource "aws_security_group" "db_sg" {
  name        = "${var.project}-db-sg"
  description = "Allow DB port from app tier only"
  vpc_id      = aws_vpc.data_vpc.id
  ingress {
    description     = "DB port from app tier"
    from_port       = var.db_port
    to_port         = var.db_port
    protocol        = "tcp"
    security_groups = [aws_security_group.app_sg.id]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = {
    Name = "${var.project}-db-sg"
  }
}
# ECR
resource "aws_ecr_repository" "api_repo" {
  name                 = var.ecr_repo_name
  image_tag_mutability = "MUTABLE"
  force_delete         = true
  tags = {
    Name = "${var.project}-ecr"
  }
}
# BUILD AND PUSH DOCKER IMAGE
resource "null_resource" "build_and_push_image" {
  triggers = {
    dockerfile_hash = filemd5("${path.module}/../app/api/Dockerfile")
    app_hash        = filemd5("${path.module}/../app/api/app.py")
    reqs_hash       = filemd5("${path.module}/../app/api/requirements.txt")
  }
  provisioner "local-exec" {
    command = <<-EOT
      set -e
      aws ecr get-login-password --region ${var.region} | \
        docker login \
        --username AWS \
        --password-stdin ${data.aws_caller_identity.current.account_id}.dkr.ecr.${var.region}.amazonaws.com
      docker build \
        -t ${var.ecr_repo_name}:latest \
        ${path.module}/../app/api
      docker tag \
        ${var.ecr_repo_name}:latest \
        ${aws_ecr_repository.api_repo.repository_url}:latest
      docker push \
        ${aws_ecr_repository.api_repo.repository_url}:latest
    EOT
  }
  depends_on = [
    aws_ecr_repository.api_repo
  ]
}
# IAM ROLE FOR APP EC2
resource "aws_iam_role" "app_ec2_role" {
  name = "${var.project}-app-ec2-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
    }]
  })
}
resource "aws_iam_role_policy_attachment" "ecr_read_only" {
  role       = aws_iam_role.app_ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}
resource "aws_iam_instance_profile" "app_ec2_profile" {
  name = "${var.project}-app-ec2-profile"
  role = aws_iam_role.app_ec2_role.name
}
# RDS SUBNET GROUP
resource "aws_db_subnet_group" "db_subnet_group" {
  name = "${var.project}-db-subnet-group"
  subnet_ids = [
    aws_subnet.db_a.id,
    aws_subnet.db_b.id
  ]
  tags = {
    Name = "${var.project}-db-subnet-group"
  }
}
# RDS POSTGRESQL
resource "aws_db_instance" "db" {
  identifier = "${var.project}-db"
  engine         = var.db_engine
  engine_version = "16.9"
  instance_class    = var.db_instance_class
  allocated_storage = 20
  db_name  = var.db_name
  username = var.db_username
  password = var.db_password
  port = var.db_port
  db_subnet_group_name   = aws_db_subnet_group.db_subnet_group.name
  vpc_security_group_ids = [aws_security_group.db_sg.id]
  multi_az            = false
  publicly_accessible = false
  skip_final_snapshot = true
  deletion_protection = false
}
# EC2: APP TIER
resource "aws_instance" "app" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.app_private.id
  private_ip             = local.app_private_ip
  vpc_security_group_ids = [aws_security_group.app_sg.id]
  iam_instance_profile = aws_iam_instance_profile.app_ec2_profile.name
  key_name = var.key_name
  tags = {
    Name = "${var.project}-app"
  }
  user_data = <<-EOF
    #!/bin/bash
    set -euxo pipefail
    apt-get update -y
    apt-get install -y docker.io awscli
    systemctl enable --now docker
    ACCOUNT_ID="${data.aws_caller_identity.current.account_id}"
    REGION="${var.region}"
    REPO_URL="${aws_ecr_repository.api_repo.repository_url}"
    aws ecr get-login-password --region "$REGION" | \
      docker login \
      --username AWS \
      --password-stdin "$ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com"
    docker pull "$REPO_URL:latest"
    docker rm -f nimbuscart-api >/dev/null 2>&1 || true
    docker run -d \
      --name nimbuscart-api \
      --restart unless-stopped \
      -p ${var.app_port}:${var.app_port} \
      -e DB_HOST="${aws_db_instance.db.address}" \
      -e DB_PORT="${var.db_port}" \
      -e DB_NAME="${var.db_name}" \
      -e DB_USER="${var.db_username}" \
      -e DB_PASSWORD="${var.db_password}" \
      "$REPO_URL:latest"
  EOF
  depends_on = [
    null_resource.build_and_push_image,
    aws_db_instance.db,
    aws_route.app_private_to_data,
    aws_route.data_to_app_private
  ]
}
# EC2: WEB TIER
resource "aws_instance" "web" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.web_sg.id]
  key_name                    = var.key_name
  associate_public_ip_address = true
  tags = {
    Name = "${var.project}-web"
  }
  # Install nginx
  user_data = <<-EOF
    #!/bin/bash
    set -e
    apt-get update -y
    apt-get install -y nginx
    chmod 755 /home/ubuntu
    mkdir -p /home/ubuntu/web
    chown -R ubuntu:ubuntu /home/ubuntu/web
    chmod 755 /home/ubuntu/web
    systemctl enable nginx
    systemctl start nginx
  EOF
  connection {
    type        = "ssh"
    host        = self.public_ip
    user        = "ubuntu"
    private_key = file(var.private_key_path)
  }
  provisioner "remote-exec" {
    inline = [
      "cloud-init status --wait",
      "sudo mkdir -p /home/ubuntu/web",
      "sudo chown ubuntu:ubuntu /home/ubuntu/web",
      "sudo chmod 755 /home/ubuntu /home/ubuntu/web"
    ]
  }
  # Copy frontend
  provisioner "file" {
    source = "${path.module}/../app/frontend/index.html"
    destination = "/home/ubuntu/web/index.html"
  }
  # Copy nginx configuration
  provisioner "file" {
    content = <<-NGINX
server {
    listen 80 default_server;
    root /home/ubuntu/web;
    index index.html;
    location / {
        try_files $uri /index.html;
    }
    location /api/ {
        proxy_pass http://${local.app_private_ip}:${var.app_port}/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
NGINX
    destination = "/tmp/nimbuscart.conf"
  }
  # Configure nginx
  provisioner "remote-exec" {
    inline = [
      "cloud-init status --wait",
      "sudo rm -f /etc/nginx/sites-enabled/default",
      "sudo mkdir -p /etc/nginx/sites-available",
      "sudo cp /tmp/nimbuscart.conf /etc/nginx/sites-available/nimbuscart.conf",
      "sudo ln -sf /etc/nginx/sites-available/nimbuscart.conf /etc/nginx/sites-enabled/nimbuscart.conf",
      "sudo nginx -t",
      "sudo systemctl enable nginx",
      "sudo systemctl restart nginx"
    ]
  }
  depends_on = [
    aws_instance.app
  ]
}
