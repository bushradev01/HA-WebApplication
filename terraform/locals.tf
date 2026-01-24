locals {
  # Common tags to be applied to all resources
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
    CreatedAt   = timestamp()
  }

  # Availability zone mappings
  az_names = {
    az_a = var.availability_zones[0]
    az_b = var.availability_zones[1]
  }

  # Backend server configuration
  backend_config = {
    web_1 = {
      name = "${var.project_name}-web-1"
      az   = local.az_names.az_a
      type = "primary"
    }
    web_2 = {
      name = "${var.project_name}-web-2"
      az   = local.az_names.az_b
      type = "primary"
    }
    web_3 = {
      name = "${var.project_name}-web-3"
      az   = local.az_names.az_a
      type = "backup"
    }
  }
}