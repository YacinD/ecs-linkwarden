resource "aws_route53_zone" "main" {
  name = var.domain_name
}

module "vpc" {
  source       = "./modules/vpc"
  project_name = var.project_name
  vpc_cidr     = var.vpc_cidr
}

module "security" {
  source       = "./modules/security"
  project_name = var.project_name
  vpc_id       = module.vpc.vpc_id
  vpc_cidr     = var.vpc_cidr
}

data "aws_caller_identity" "current" {}

module "iam" {
  source            = "./modules/iam"
  project_name      = var.project_name
  github_repository = var.github_repository
  account_id        = data.aws_caller_identity.current.account_id
}

module "rds" {
  source             = "./modules/rds"
  project_name       = var.project_name
  private_subnet_ids = module.vpc.private_subnet_ids
  database_sg_id     = module.security.database_sg_id
}

module "acm" {
  source     = "./modules/acm"
  app_domain = var.app_domain
  zone_id    = aws_route53_zone.main.zone_id
}

module "alb" {
  source            = "./modules/alb"
  project_name      = var.project_name
  vpc_id            = module.vpc.vpc_id
  public_subnet_ids = module.vpc.public_subnet_ids
  alb_sg_id         = module.security.alb_sg_id
  certificate_arn   = module.acm.certificate_arn
}

module "ecs" {
  source             = "./modules/ecs"
  project_name       = var.project_name
  aws_region         = var.aws_region
  private_subnet_ids = module.vpc.private_subnet_ids
  app_sg_id          = module.security.app_sg_id
  efs_sg_id          = module.security.efs_sg_id
  execution_role_arn = module.iam.execution_role_arn
  task_role_arn      = module.iam.task_role_arn
  ecr_repository_url = var.ecr_repository_url
  image_tag          = var.image_tag
  app_desired_count  = var.app_desired_count
  target_group_arn   = module.alb.target_group_arn
  database_url       = module.rds.database_url
  secret_arn         = module.rds.secret_arn
  vpc_id             = module.vpc.vpc_id
}

module "route53" {
  source       = "./modules/route53"
  zone_id      = aws_route53_zone.main.zone_id
  app_domain   = var.app_domain
  alb_dns_name = module.alb.alb_dns_name
  alb_zone_id  = module.alb.alb_zone_id
}
