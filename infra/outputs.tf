output "ecr_repository_url" {
  value = var.ecr_repository_url
}

output "ecs_cluster_name" {
  value = module.ecs.cluster_name
}

output "ecs_service_name" {
  value = module.ecs.service_name
}

output "alb_dns_name" {
  value = module.alb.alb_dns_name
}

output "application_url" {
  value = "https://${var.app_domain}"
}

output "rds_endpoint" {
  value = module.rds.database_endpoint
}

output "github_actions_role_arn" {
  value = module.iam.github_actions_role_arn
}

output "route53_nameservers" {
  value = aws_route53_zone.main.name_servers
}

output "route53_zone_id" {
  description = "Route 53 hosted zone ID"
  value       = aws_route53_zone.main.zone_id
}
