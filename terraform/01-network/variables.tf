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

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
}

variable "public_subnet_a_cidr" {
  description = "CIDR for the first public subnet."
  type        = string
}

variable "public_subnet_b_cidr" {
  description = "CIDR for the second public subnet."
  type        = string
}

variable "db_subnet_a_cidr" {
  description = "CIDR for the first database subnet."
  type        = string
}

variable "db_subnet_b_cidr" {
  description = "CIDR for the second database subnet."
  type        = string
}
