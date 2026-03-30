variable "aws_region" {
  description = "AWS region for the deployment."
  type        = string
  default     = "us-east-1"
}

variable "aws_profile" {
  description = "AWS CLI profile used by Terraform."
  type        = string
  default     = "tgwe"
}

variable "project_name" {
  description = "Project name used for resource naming."
  type        = string
  default     = "clsn-test"
}

variable "environment" {
  description = "Environment name."
  type        = string
  default     = "dev"
}

variable "vpc_cidr" {
  description = "Primary CIDR block for the VPC."
  type        = string
  default     = "10.42.0.0/16"
}

variable "az_count" {
  description = "Number of availability zones to use."
  type        = number
  default     = 2
}

variable "nat_gateway_configuration" {
  description = "NAT Gateway placement strategy for the VPC module."
  type        = string
  default     = "all_azs"

  validation {
    condition     = contains(["single_az", "all_azs"], var.nat_gateway_configuration)
    error_message = "nat_gateway_configuration must be either single_az or all_azs."
  }
}

variable "public_api_stage_name" {
  description = "Stage name for the public API."
  type        = string
  default     = "v1"
}

variable "private_api_stage_name" {
  description = "Stage name for the private API."
  type        = string
  default     = "internal"
}

variable "lambda_definitions" {
  description = "Lambda functions to provision in the environment."
  type = map(object({
    description          = string
    service_tier         = string
    runtime              = string
    handler              = string
    architecture         = string
    memory_size          = number
    timeout              = number
    reserved_concurrency = optional(number)
    environment          = optional(map(string), {})
    api_integrations = optional(list(object({
      enabled       = bool
      route_key     = string
      authorization = string
    })), [])
    policy_statements = optional(list(object({
      sid       = string
      actions   = list(string)
      resources = list(string)
    })), [])
  }))
  default = {}

  validation {
    condition = alltrue([
      for _, definition in var.lambda_definitions :
      contains(["public", "private", "isolated"], definition.service_tier)
    ])
    error_message = "Each lambda definition service_tier must be one of public, private, or isolated."
  }
}
