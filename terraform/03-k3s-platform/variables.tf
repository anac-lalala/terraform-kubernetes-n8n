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
  description = "CIDR allowed to access SSH and Kubernetes API."
  type        = string
}

variable "instance_type_k3s_server" {
  description = "Instance type for the K3s server node."
  type        = string
  default     = "t3.small"
}

variable "instance_type_k3s_worker" {
  description = "Instance type for the K3s worker node."
  type        = string
  default     = "t3.small"
}

variable "root_volume_size" {
  description = "Root disk size in GB for all EC2 instances."
  type        = number
  default     = 25
}
