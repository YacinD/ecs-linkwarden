variable "aws_region" {
  type    = string
  default = "eu-west-2"
}

variable "state_bucket_name" {
  type    = string
  default = "ecs-linkwarden-terraform-state-yacin"
}

variable "ecr_repository_name" {
  type    = string
  default = "ecs-linkwarden"
}
