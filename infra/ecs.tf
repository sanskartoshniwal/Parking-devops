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
  family                   = "parking-demo-task"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]

  cpu                      = "256"
  memory                   = "512"

  execution_role_arn = aws_iam_role.ecs_task_execution.arn

  container_definitions = jsonencode([
    {
      name      = "parking-dashboard"
      image     = "public.ecr.aws/nginx/nginx:stable-alpine"
      essential = true

      cpu    = 128
      memory = 256

      portMappings = [{
        containerPort = 80
        protocol      = "tcp"
      }]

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
}

resource "aws_security_group" "ecs_task" {
  name        = "parking-demo-fargate-sg"
  description = "Allow application traffic only from ALB"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}