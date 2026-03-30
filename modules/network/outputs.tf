output "execute_api_vpc_endpoint_id" {
  value = aws_vpc_endpoint.interface["execute-api"].id
}

output "isolated_subnet_ids" {
  value = module.vpc.intra_subnets
}

output "private_subnet_ids" {
  value = module.vpc.private_subnets
}

output "vpc_id" {
  value = module.vpc.vpc_id
}
