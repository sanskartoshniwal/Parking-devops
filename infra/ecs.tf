resource "aws_ecs_cluster" "main" {
  name = local.ecs_cluster_name


  tags = {
    Name = local.ecs_cluster_name
  }
}

resource "aws_cloudwatch_log_group" "app" {
  name              = local.log_group_name
  retention_in_days = 7

  tags = {
    Name = local.log_group_name
  }
}

# A bootstrap task definition is registered with the service at desired_count = 0.
# The first successful GitHub Actions deployment replaces its image with the commit-SHA image in ECR.
resource "aws_ecs_task_definition" "app" {
  family                   = local.ecs_task_family
  requires_compatibilities = ["EC2"]
  network_mode             = "bridge"
  cpu                      = "128"
  memory                   = "128"
  execution_role_arn       = aws_iam_role.ecs_task_execution.arn

  container_definitions = jsonencode([
    {
      name      = local.container_name
      image     = "public.ecr.aws/nginx/nginx:stable-alpine"
      essential = true
      cpu       = 128
      memory    = 128
      portMappings = [
        {
          containerPort = 80
          hostPort      = 0
          protocol      = "tcp"
        }
      ]
      healthCheck = {
        command     = ["CMD-SHELL", "wget -q -O /dev/null http://127.0.0.1/health.json || exit 1"]
        interval    = 30
        timeout     = 5
        retries     = 3
        startPeriod = 10
      }
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.app.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "ecs"
        }
      }
    }
  ])

  tags = {
    Name = local.ecs_task_family
  }
}

resource "aws_ecs_service" "app" {
  name            = local.ecs_service_name
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.app.arn
  launch_type     = "EC2"
  desired_count   = 0

  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200
  health_check_grace_period_seconds  = 60
  enable_ecs_managed_tags            = true
  propagate_tags                     = "SERVICE"

  lifecycle {
    ignore_changes = [
      desired_count,
      task_definition
    ]
  }

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.app.arn
    container_name   = local.container_name
    container_port   = 80
  }

  depends_on = [aws_lb_listener.http]

  # GitHub Actions owns the desired count and task-definition revision after initial provisioning.
  lifecycle {
    ignore_changes = [desired_count, task_definition]
  }

  tags = {
    Name = local.ecs_service_name
  }
}
