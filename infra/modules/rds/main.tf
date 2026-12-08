variable "project_name" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "database_sg_id" {
  type = string
}

resource "random_password" "database" {
  length  = 32
  special = false
}

resource "random_password" "nextauth" {
  length  = 48
  special = false
}

resource "random_password" "meili" {
  length  = 48
  special = false
}

resource "aws_db_subnet_group" "main" {
  name       = "${var.project_name}-db-subnets"
  subnet_ids = var.private_subnet_ids
}

resource "aws_db_instance" "main" {
  identifier              = "${var.project_name}-postgres"
  engine                  = "postgres"
  engine_version          = "16"
  instance_class          = "db.t3.micro"
  allocated_storage       = 20
  max_allocated_storage   = 50
  storage_type            = "gp3"
  storage_encrypted       = true
  db_name                 = "linkwarden"
  username                = "linkwarden"
  password                = random_password.database.result
  port                    = 5432
  db_subnet_group_name    = aws_db_subnet_group.main.name
  vpc_security_group_ids  = [var.database_sg_id]
  publicly_accessible     = false
  multi_az                = false
  backup_retention_period = 1
  deletion_protection     = false
  skip_final_snapshot     = true
  apply_immediately       = true
}

resource "aws_secretsmanager_secret" "application" {
  name = "${var.project_name}-application-secrets"
}

resource "aws_secretsmanager_secret_version" "application" {
  secret_id = aws_secretsmanager_secret.application.id

  secret_string = jsonencode({
    DATABASE_URL     = "postgresql://linkwarden:${urlencode(random_password.database.result)}@${aws_db_instance.main.address}:5432/linkwarden"
    NEXTAUTH_SECRET  = random_password.nextauth.result
    MEILI_MASTER_KEY = random_password.meili.result
  })
}

output "database_endpoint" {
  value = aws_db_instance.main.address
}

output "database_url" {
  value     = "postgresql://linkwarden:${urlencode(random_password.database.result)}@${aws_db_instance.main.address}:5432/linkwarden"
  sensitive = true
}

output "secret_arn" {
  value = aws_secretsmanager_secret.application.arn
}
