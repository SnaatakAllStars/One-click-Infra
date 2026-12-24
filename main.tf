locals {
  name_prefix = "${var.environment}-${var.project_name}"
}

module "vpc" {
  source = "./modules/vpc"

  name_prefix          = local.name_prefix
  vpc_cidr             = var.vpc_cidr
  azs                  = var.azs
  public_subnet_cidrs  = var.public_subnet_cidrs
  frontend_subnet_cidr = var.frontend_subnet_cidr
  backend_subnet_cidr  = var.backend_subnet_cidr
  database_subnet_cidr = var.database_subnet_cidr
}

module "security" {
  source = "./modules/security"

  name_prefix           = local.name_prefix
  vpc_id                = module.vpc.vpc_id
  bastion_allowed_cidrs = var.bastion_allowed_cidrs
}

module "alb" {
  source = "./modules/alb"

  name_prefix       = local.name_prefix
  vpc_id            = module.vpc.vpc_id
  public_subnet_ids = module.vpc.public_subnet_ids
  alb_sg_id         = module.security.alb_sg_id
}

module "route53" {
  source = "./modules/route53"

  hosted_zone_id = var.hosted_zone_id
  record_name    = var.record_name
  alb_dns_name   = module.alb.alb_dns_name
  alb_zone_id    = module.alb.alb_zone_id
}

module "compute" {
  source = "./modules/compute"

  name_prefix        = local.name_prefix
  key_name           = var.key_name
  os_type            = var.os_type
  public_a_subnet_id = module.vpc.public_a_subnet_id
  frontend_subnet_id = module.vpc.frontend_subnet_id
  backend_subnet_id  = module.vpc.backend_subnet_id
  database_subnet_id = module.vpc.database_subnet_id
  bastion_sg_id      = module.security.bastion_sg_id
  frontend_sg_id     = module.security.frontend_sg_id
  backend_sg_ids     = module.security.backend_sg_ids
  database_sg_ids    = module.security.database_sg_ids
  target_group_arns  = module.alb.target_group_arns
}
