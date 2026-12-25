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

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, 2)

  vpc_name         = "${var.project_name}-vpc"
  alb_name         = "${var.project_name}-alb"
  ecr_repository   = "parking-dashboard"
  ecs_cluster_name = "${var.project_name}-cluster"
  ecs_service_name = "${var.project_name}-service"
  ecs_task_family  = "${var.project_name}-task"
  container_name   = "parking-dashboard"
  log_group_name   = "/ecs/${var.project_name}"

  # GitHub's immutable subject format for repositories created after 15 July 2026.
  github_oidc_subject = "repo:${var.github_owner}@${var.github_owner_id}/${var.github_repository}@${var.github_repository_id}:ref:refs/heads/${var.github_branch}"
}
