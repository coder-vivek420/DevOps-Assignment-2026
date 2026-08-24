output "web_public_ip" {
  description = "Public IP of the web tier EC2 instance (nginx)"
  value       = aws_instance.web.public_ip
}
output "app_private_ip" {
  description = "Private IP of the app tier EC2 instance (API container)"
  value       = local.app_private_ip
}
output "db_endpoint" {
  description = "RDS endpoint (host:port) for the products database"
  value       = aws_db_instance.db.endpoint
}
output "peering_connection_id" {
  description = "VPC peering connection ID between app-vpc and data-vpc"
  value       = aws_vpc_peering_connection.app_to_data.id
}
output "nat_gateway_public_ip" {
  description = "Public (Elastic) IP of the NAT gateway used by the app tier"
  value       = aws_eip.nat.public_ip
}
output "frontend_url" {
  description = "URL of the NimbusCart frontend"
  value       = "http://${aws_instance.web.public_ip}/"
}
