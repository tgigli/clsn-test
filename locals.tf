locals {
  name_prefix = "${var.project_name}-${var.environment}"

  common_tags = {
    Environment = var.environment
    ManagedBy   = "Terraform"
    Project     = var.project_name
  }

  interface_endpoint_services = toset([
    "execute-api",
    "logs",
    "sts",
  ])
}
