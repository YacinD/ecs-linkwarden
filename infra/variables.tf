variable "project_name" {
  type    = string
  default = "ecs-linkwarden"
}

variable "aws_region" {
  type    = string
  default = "eu-west-2"
}

variable "owner" {
  type    = string
  default = "Yacin Djama"
}

variable "environment" {
  type    = string
  default = "prod"
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "domain_name" {
  type    = string
  default = "ecsv1.online"
}

variable "app_domain" {
  type    = string
  default = "linkwarden.ecsv1.online"
}

variable "github_repository" {
  type    = string
  default = "YacinD/ecs-linkwarden"
}

variable "image_tag" {
  type    = string
  default = "bootstrap"
}

variable "app_desired_count" {
  type    = number
  default = 0
}


variable "ecr_repository_url" {
  type    = string
  default = "886900676815.dkr.ecr.eu-west-2.amazonaws.com/ecs-linkwarden"
}
