output "public_api_url" {
  description = "Invoke URL for the public API."
  value       = module.apis.public_api_url
}

output "private_api_url" {
  description = "Private invoke URL for the internal API. Reachable only through the execute-api VPC endpoint."
  value       = module.apis.private_api_url
}

output "processed_data_bucket_name" {
  description = "S3 bucket that receives processed sensitive data."
  value       = module.storage.processed_data_bucket_name
}

output "vpc_id" {
  description = "VPC identifier."
  value       = module.network.vpc_id
}

output "private_subnet_ids" {
  description = "Private subnet IDs with internet egress through NAT."
  value       = module.network.private_subnet_ids
}

output "isolated_subnet_ids" {
  description = "Isolated subnet IDs with no default internet egress."
  value       = module.network.isolated_subnet_ids
}

output "execute_api_vpc_endpoint_id" {
  description = "VPC endpoint ID used to reach the private API."
  value       = module.network.execute_api_vpc_endpoint_id
}
