data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  project_slug = replace(replace(lower(var.project_name), " ", "-"), "_", "-")
  name_prefix  = "${local.project_slug}-${var.environment}"

  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}
