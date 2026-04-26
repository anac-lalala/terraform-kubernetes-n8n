variable "project_name" {
  description = "Project name used for tags and naming."
  type        = string
}

variable "environment" {
  description = "Environment tag (for example dev, test, prod)."
  type        = string
  default     = "dev"
}

variable "aws_region" {
  description = "AWS region to deploy resources."
  type        = string
}

variable "aws_profile" {
  description = "AWS profile to use for deployment."
  type        = string
  default     = "default"
}

variable "key_name" {
  description = "Existing AWS Key Pair name to access EC2 instances."
  type        = string
}

variable "allowed_ssh_cidr" {
  description = "CIDR allowed to access SSH."
  type        = string
}

variable "instance_type_db" {
  description = "Instance type for the PostgreSQL EC2 node."
  type        = string
  default     = "t3.micro"
}

variable "root_volume_size" {
  description = "Root disk size in GB for the database EC2 instance."
  type        = number
  default     = 25
}

variable "db_volume_size" {
  description = "Additional EBS data volume size in GB for PostgreSQL data."
  type        = number
  default     = 20
}

variable "n8n_db_name" {
  description = "Database name used by n8n."
  type        = string
  default     = "n8n"
}

variable "n8n_db_user" {
  description = "Database user used by n8n."
  type        = string
  default     = "n8n_user"
}

variable "n8n_db_password" {
  description = "Database password used by n8n."
  type        = string
  sensitive   = true
}
