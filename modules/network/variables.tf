variable "aws_region" {
  type = string
}

variable "az_count" {
  type = number
}

variable "interface_endpoint_services" {
  type = set(string)
}

variable "name_prefix" {
  type = string
}

variable "nat_gateway_configuration" {
  type = string
}

variable "vpc_cidr" {
  type = string
}
