output "vpc_id" {
  description = "ID of the VPC."
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "CIDR of the VPC."
  value       = aws_vpc.main.cidr_block
}

output "public_subnet_a_id" {
  description = "ID of public subnet A."
  value       = aws_subnet.public_a.id
}

output "public_subnet_b_id" {
  description = "ID of public subnet B."
  value       = aws_subnet.public_d.id
}

output "db_subnet_a_id" {
  description = "ID of database subnet A."
  value       = aws_subnet.db_a.id
}

output "db_subnet_b_id" {
  description = "ID of database subnet B."
  value       = aws_subnet.db_b.id
}

output "availability_zones" {
  description = "Selected availability zones."
  value       = [data.aws_availability_zones.available.names[0], data.aws_availability_zones.available.names[1]]
}
