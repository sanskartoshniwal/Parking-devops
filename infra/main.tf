provider "aws" {
  region = var.aws_region

  default_tags {
    tags = var.common_tags
  }
}

data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

data "aws_availability_zones" "available" {
  state = "available"
}

# AWS publishes the current ECS-optimized Amazon Linux 2023 AMI in this public SSM parameter.
data "aws_ssm_parameter" "ecs_optimized_ami" {
  name = "/aws/service/ecs/optimized-ami/amazon-linux-2023/recommended/image_id"
}

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, 2)

  vpc_name          = "${var.project_name}-vpc"
  alb_name          = "${var.project_name}-alb"
  ecr_repository    = "parking-dashboard"
  ecs_cluster_name  = "${var.project_name}-cluster"
  ecs_service_name  = "${var.project_name}-service"
  ecs_task_family   = "${var.project_name}-task"
  container_name    = "parking-dashboard"
  log_group_name    = "/ecs/${var.project_name}"

  # Repositories created after 15 July 2026 use immutable owner/repository IDs in the default OIDC sub claim.
  github_oidc_subject = "repo:${var.github_owner}@${var.github_owner_id}/${var.github_repository}@${var.github_repository_id}:ref:refs/heads/${var.github_branch}"

  common_tags = merge(var.common_tags, {
    VPC = local.vpc_name
  })
}
