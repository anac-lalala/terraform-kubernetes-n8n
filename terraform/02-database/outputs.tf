output "database_private_ip" {
  description = "Private IP of the PostgreSQL EC2 instance."
  value       = aws_instance.database.private_ip
}

output "database_public_ip" {
  description = "Public IP of the PostgreSQL EC2 instance."
  value       = aws_instance.database.public_ip
}

output "database_security_group_id" {
  description = "Security group for PostgreSQL EC2."
  value       = aws_security_group.sg_database.id
}

output "n8n_db_name" {
  description = "Database name used by n8n."
  value       = var.n8n_db_name
}

output "n8n_db_user" {
  description = "Database user used by n8n."
  value       = var.n8n_db_user
}

output "n8n_db_password" {
  description = "Database password used by n8n."
  value       = var.n8n_db_password
  sensitive   = true
}
