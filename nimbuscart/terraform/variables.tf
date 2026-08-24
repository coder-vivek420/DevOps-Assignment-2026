variable "region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "ap-south-1"
}

variable "project" {
  description = "Project prefix used for naming/tagging every resource"
  type        = string
  default     = "nimbuscart"
}

# ---------------------------------------------------------------------------
# Networking
# ---------------------------------------------------------------------------
variable "app_vpc_cidr" {
  description = "CIDR for VPC-A (app-vpc): web tier + app tier"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "Public subnet (web tier + NAT gateway) inside app-vpc"
  type        = string
  default     = "10.0.1.0/24"
}

variable "app_private_subnet_cidr" {
  description = "Private subnet (app tier) inside app-vpc"
  type        = string
  default     = "10.0.2.0/24"
}

variable "data_vpc_cidr" {
  description = "CIDR for VPC-B (data-vpc): isolated DB subnets"
  type        = string
  default     = "10.1.0.0/16"
}

variable "db_subnet_cidrs" {
  description = "Two private, fully-isolated subnets for the DB subnet group (must span 2 AZs even for a single-AZ RDS instance)"
  type        = list(string)
  default     = ["10.1.1.0/24", "10.1.2.0/24"]
}

variable "my_ip" {
  description = "Your IP in CIDR form, e.g. 1.2.3.4/32 — allowed to SSH into the web tier"
  type        = string
}

# ---------------------------------------------------------------------------
# Compute
# ---------------------------------------------------------------------------
variable "instance_type" {
  description = "EC2 instance type for both web and app tier"
  type        = string
  default     = "t3.micro"
}

variable "key_name" {
  description = "Existing EC2 key pair name used for SSH / provisioners"
  type        = string
}

variable "private_key_path" {
  description = "Local path to the private key matching key_name, used by remote-exec provisioners"
  type        = string
}

# ---------------------------------------------------------------------------
# Database
# ---------------------------------------------------------------------------
variable "db_engine" {
  description = "postgres or mysql"
  type        = string
  default     = "postgres"
}

variable "db_engine_version" {
  type    = string
  default = "16.3"
}

variable "db_instance_class" {
  type    = string
  default = "db.t3.micro"
}

variable "db_name" {
  type    = string
  default = "nimbuscart"
}

variable "db_username" {
  type    = string
  default = "nimbuscart"
}

variable "db_password" {
  description = "DB master password"
  type        = string
  sensitive   = true
}

variable "db_port" {
  type    = number
  default = 5432
}

# ---------------------------------------------------------------------------
# App image
# ---------------------------------------------------------------------------
variable "ecr_repo_name" {
  type    = string
  default = "nimbuscart-api"
}

variable "app_port" {
  description = "Port the API container listens on"
  type        = number
  default     = 8080
}
