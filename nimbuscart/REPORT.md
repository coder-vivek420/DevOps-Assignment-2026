# NimbusCart — REPORT.md
## 1. Project Overview
NimbusCart is a three-tier application deployed on AWS using Terraform.
* Frontend/Web tier: Nginx on a public EC2 instance
* App tier:Flask API running in a Docker container on a private EC2 instance
* Database tier: PostgreSQL 16 on Amazon RDS in a separate VPC
* Networking:VPC peering, private/public subnets, route tables and NAT Gateway
* Container Registry:Amazon ECR
*Infrastructure: Terraform
#2. Task A — Manual Peering Exercise
#Q1. What happens if the return route is missing?
A VPC peering connection does not automatically create routes. Both VPC route tables must contain routes for the other VPC's CIDR.
If the `app-vpc → data-vpc` route exists but the return route is missing:
* The request can reach the DB VPC.
* The DB response cannot find a route back to the app VPC.
* The connection therefore times out.
*Broken direction: `data-vpc → app-vpc` return path.
Adding the missing peering route fixes the connection.
#Q2. Why does the DB subnet not need a NAT Gateway?
The DB only needs to communicate with the application VPC through the VPC peering connection. It does not need internet access.
NAT Gateway is required for private instances that need to initiate outbound internet connections. Since the DB subnet does not require this, no NAT Gateway is needed.
#3. Task B — AWS Deployment
The infrastructure was deployed using Terraform.
### Network
* Application VPC with public and private subnets
* Separate data VPC
* VPC peering between application and data VPC
* Public route table with Internet Gateway
* Private application route table with NAT Gateway
* Data VPC route table with peering routes
* Security groups restricting tier-to-tier access
### Application
The web EC2 instance runs Nginx and proxies `/api/*` requests to the private application EC2 instance.
The application EC2 instance is configured automatically through Terraform user-data:
1. Installs Docker and AWS CLI
2. Logs into Amazon ECR
3. Pulls the NimbusCart API image
4. Runs the container on port 8080
5. Passes the RDS connection details as environment variables
#Database
PostgreSQL 16 is deployed using Amazon RDS with a DB subnet group spanning two Availability Zones.
#4. Verification
The following tests were successfully completed:
#API Health
```text
GET /health
HTTP/1.1 200 OK
{"status":"ok"}
``
#API Through Nginx
```text
GET /api/items
HTTP/1.1 200 OK
[]
``
#Create Item
```text
POST /api/items
HTTP/1.1 201 CREATED
{"id":2,"name":"Laptop","price":50000.0,"stock":10}
``
These tests confirm that:
*Browser → Nginx → Private App EC2 → Docker API → RDS
is working correctly.
---
# 5. Task C — Conceptual Answers
#1. Why must the DB subnet group contain multiple AZs?
RDS requires a DB subnet group to span at least two Availability Zones so that AWS has subnets available for failover, maintenance and future Multi-AZ configurations.
#2. Security Groups vs NACLs
Security groups are stateful and operate at the instance level. NACLs are stateless and operate at the subnet level.
Because NACLs are stateless, both inbound and outbound traffic must be explicitly allowed.
#3. Why should the DB not be publicly accessible?
The database contains application data and should only accept connections from the application tier. Keeping it private reduces the attack surface.
#4. Why use IAM roles instead of AWS credentials?
The EC2 application instance uses an IAM role to access ECR. This avoids storing AWS access keys on the server.
#5. Why are Terraform `local-exec` provisioners discouraged?
Terraform cannot fully track or manage the external side effects of arbitrary shell commands. They are therefore less reproducible and less manageable than normal Terraform resources.
For this assignment, `local-exec` is acceptable for the Docker image build and ECR push because it is a controlled training environment.
#6. Why is the Terraform backend bootstrapped separately?
The S3 backend must already exist before Terraform can store its state there. Therefore, the backend infrastructure must be created separately before the main Terraform configuration uses it.
---
## 6. Final Status
* Terraform infrastructure deployed
* VPCs and subnets created
*VPC peering configured
*Route tables configured
* NAT Gateway configured
* Nginx web tier working
*  Docker API deployed to private app tier
*  ECR image deployed
*  RDS PostgreSQL connected
*`/health` returns 200
*  `/api/items` returns 200
*  POST `/api/items` successfully creates an item
* Frontend accessible through public IP
