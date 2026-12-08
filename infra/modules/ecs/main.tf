variable "project_name" {
  type = string
}

variable "aws_region" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "app_sg_id" {
  type = string
}

variable "efs_sg_id" {
  type = string
}

variable "execution_role_arn" {
  type = string
}

variable "task_role_arn" {
  type = string
}

variable "ecr_repository_url" {
  type = string
}

variable "image_tag" {
  type = string
}

variable "app_desired_count" {
  type = number
}

variable "target_group_arn" {
  type = string
}

variable "database_url" {
  type      = string
  sensitive = true
}

variable "secret_arn" {
  type = string
}

variable "vpc_id" {
  type = string
}

resource "aws_ecs_cluster" "main" {
  name = "${var.project_name}-cluster"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }
}

resource "aws_cloudwatch_log_group" "app" {
  name              = "/ecs/${var.project_name}/app"
  retention_in_days = 14
}

resource "aws_cloudwatch_log_group" "meili" {
  name              = "/ecs/${var.project_name}/meilisearch"
  retention_in_days = 14
}

resource "aws_efs_file_system" "main" {
  encrypted = true
}

resource "aws_efs_access_point" "app" {
  file_system_id = aws_efs_file_system.main.id

  root_directory {
    path = "/linkwarden"

    creation_info {
      owner_uid   = 1000
      owner_gid   = 1000
      permissions = "0755"
    }
  }

  posix_user {
    uid = 1000
    gid = 1000
  }
}

resource "aws_efs_access_point" "meili" {
  file_system_id = aws_efs_file_system.main.id

  root_directory {
    path = "/meilisearch"

    creation_info {
      owner_uid   = 1000
      owner_gid   = 1000
      permissions = "0755"
    }
  }

  posix_user {
    uid = 1000
    gid = 1000
  }
}

resource "aws_efs_mount_target" "main" {
  count           = length(var.private_subnet_ids)
  file_system_id  = aws_efs_file_system.main.id
  subnet_id       = var.private_subnet_ids[count.index]
  security_groups = [var.efs_sg_id]
}

resource "aws_service_discovery_private_dns_namespace" "main" {
  name = "${var.project_name}.local"
  vpc  = var.vpc_id
}

resource "aws_service_discovery_service" "meili" {
  name = "meilisearch"

  dns_config {
    namespace_id = aws_service_discovery_private_dns_namespace.main.id

    dns_records {
      ttl  = 10
      type = "A"
    }

    routing_policy = "MULTIVALUE"
  }

}

resource "aws_ecs_task_definition" "meili" {
  family                   = "${var.project_name}-meilisearch"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = "512"
  memory                   = "1024"
  execution_role_arn       = var.execution_role_arn
  task_role_arn            = var.task_role_arn

  volume {
    name = "meili-data"

    efs_volume_configuration {
      file_system_id     = aws_efs_file_system.main.id
      transit_encryption = "ENABLED"

      authorization_config {
        access_point_id = aws_efs_access_point.meili.id
        iam             = "DISABLED"
      }
    }
  }

  container_definitions = jsonencode([{
    name      = "meilisearch"
    image     = "getmeili/meilisearch:v1.13.3"
    essential = true

    portMappings = [{
      containerPort = 7700
      hostPort      = 7700
      protocol      = "tcp"
    }]

    environment = [{
      name  = "MEILI_ENV"
      value = "production"
    }]

    secrets = [{
      name      = "MEILI_MASTER_KEY"
      valueFrom = "${var.secret_arn}:MEILI_MASTER_KEY::"
    }]

    mountPoints = [{
      sourceVolume  = "meili-data"
      containerPath = "/meili_data"
      readOnly      = false
    }]

    logConfiguration = {
      logDriver = "awslogs"
      options = {
        awslogs-group         = aws_cloudwatch_log_group.meili.name
        awslogs-region        = var.aws_region
        awslogs-stream-prefix = "meilisearch"
      }
    }
  }])
}

resource "aws_ecs_service" "meili" {
  name            = "${var.project_name}-meilisearch"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.meili.arn
  desired_count   = 1
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [var.app_sg_id]
    assign_public_ip = false
  }

  service_registries {
    registry_arn = aws_service_discovery_service.meili.arn
  }

  depends_on = [aws_efs_mount_target.main]
}

resource "aws_ecs_task_definition" "app" {
  family                   = "${var.project_name}-app"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = "1024"
  memory                   = "2048"
  execution_role_arn       = var.execution_role_arn
  task_role_arn            = var.task_role_arn

  volume {
    name = "linkwarden-data"

    efs_volume_configuration {
      file_system_id     = aws_efs_file_system.main.id
      transit_encryption = "ENABLED"

      authorization_config {
        access_point_id = aws_efs_access_point.app.id
        iam             = "DISABLED"
      }
    }
  }

  container_definitions = jsonencode([{
    name      = "linkwarden"
    image     = "${var.ecr_repository_url}:${var.image_tag}"
    essential = true

    portMappings = [{
      containerPort = 3000
      hostPort      = 3000
      protocol      = "tcp"
    }]

    environment = [
      {
        name  = "NEXTAUTH_URL"
        value = "https://linkwarden.ecsv1.online/api/v1/auth"
      },
      {
        name  = "MEILI_HOST"
        value = "http://meilisearch.ecs-linkwarden.local:7700"
      },
      {
        name  = "STORAGE_FOLDER"
        value = "/data/data"
      },
      {
        name  = "NEXT_PUBLIC_DISABLE_REGISTRATION"
        value = "false"
      }
    ]

    secrets = [
      {
        name      = "DATABASE_URL"
        valueFrom = "${var.secret_arn}:DATABASE_URL::"
      },
      {
        name      = "NEXTAUTH_SECRET"
        valueFrom = "${var.secret_arn}:NEXTAUTH_SECRET::"
      },
      {
        name      = "MEILI_MASTER_KEY"
        valueFrom = "${var.secret_arn}:MEILI_MASTER_KEY::"
      }
    ]

    mountPoints = [{
      sourceVolume  = "linkwarden-data"
      containerPath = "/data/data"
      readOnly      = false
    }]

    logConfiguration = {
      logDriver = "awslogs"
      options = {
        awslogs-group         = aws_cloudwatch_log_group.app.name
        awslogs-region        = var.aws_region
        awslogs-stream-prefix = "linkwarden"
      }
    }
  }])
}

resource "aws_ecs_service" "app" {
  name            = "${var.project_name}-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.app.arn
  desired_count   = var.app_desired_count
  launch_type     = "FARGATE"

  deployment_minimum_healthy_percent = 0
  deployment_maximum_percent         = 100

  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [var.app_sg_id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = var.target_group_arn
    container_name   = "linkwarden"
    container_port   = 3000
  }

  depends_on = [
    aws_ecs_service.meili,
    aws_efs_mount_target.main
  ]
}

output "cluster_name" {
  value = aws_ecs_cluster.main.name
}

output "service_name" {
  value = aws_ecs_service.app.name
}
