variable "aws_region" {
  type = string
}

variable "execute_api_vpce_id" {
  type = string
}

variable "lambda_integrations" {
  type = map(object({
    api_integration = object({
      enabled       = bool
      route_key     = string
      authorization = string
    })
    service_tier  = string
    function_arn  = string
    function_name = string
    invoke_arn    = string
  }))
}

variable "name_prefix" {
  type = string
}

variable "private_api_stage_name" {
  type = string
}

variable "public_api_stage_name" {
  type = string
}
