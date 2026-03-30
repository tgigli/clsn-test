module "network" {
  source = "./modules/network"

  aws_region                  = var.aws_region
  az_count                    = var.az_count
  interface_endpoint_services = local.interface_endpoint_services
  name_prefix                 = local.name_prefix
  nat_gateway_configuration   = var.nat_gateway_configuration
  vpc_cidr                    = var.vpc_cidr
}

module "storage" {
  source = "./modules/storage"

  name_prefix = local.name_prefix
}

module "lambdas" {
  source = "./modules/lambdas"

  lambda_definitions    = var.lambda_definitions
  name_prefix           = local.name_prefix
  private_subnet_ids    = module.network.private_subnet_ids
  isolated_subnet_ids   = module.network.isolated_subnet_ids
  security_group_vpc_id = module.network.vpc_id
}

module "apis" {
  source = "./modules/apis"

  aws_region             = var.aws_region
  execute_api_vpce_id    = module.network.execute_api_vpc_endpoint_id
  lambda_integrations    = module.lambdas.lambda_integrations
  name_prefix            = local.name_prefix
  private_api_stage_name = var.private_api_stage_name
  public_api_stage_name  = var.public_api_stage_name
}

module "security" {
  source = "./modules/security"

  name_prefix          = local.name_prefix
  public_api_stage_arn = module.apis.public_api_stage_arn
}
