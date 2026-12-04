output "vpc_id" {
  description = "ID of the project VPC."
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "IPv4 CIDR assigned to the VPC."
  value       = aws_vpc.main.cidr_block
}

output "availability_zones" {
  description = "The two Availability Zones used by the lab."
  value       = local.availability_zones
}

output "public_subnet_ids" {
  description = "IDs of the public subnets."
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs of the private subnets."
  value       = aws_subnet.private[*].id
}

output "internet_gateway_id" {
  description = "ID of the Internet Gateway."
  value       = aws_internet_gateway.main.id
}

output "public_route_table_id" {
  description = "ID of the public route table."
  value       = aws_route_table.public.id
}

output "private_route_table_id" {
  description = "ID of the isolated private route table."
  value       = aws_route_table.private.id
}

output "baseline_security_group_id" {
  description = "ID of the baseline security group. It has no ingress rules."
  value       = aws_security_group.baseline.id
}
