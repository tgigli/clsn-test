variable "lambda_definitions" {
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
}

variable "name_prefix" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "isolated_subnet_ids" {
  type = list(string)
}

variable "security_group_vpc_id" {
  type = string
}
