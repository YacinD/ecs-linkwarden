terraform {
  backend "s3" {
    bucket       = "ecs-linkwarden-terraform-state-yacin"
    key          = "ecs-linkwarden/bootstrap/terraform.tfstate"
    region       = "eu-west-2"
    encrypt      = true
    use_lockfile = true
  }
}
