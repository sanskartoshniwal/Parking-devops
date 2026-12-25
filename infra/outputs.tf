output "aws_region" {
  description = "AWS region used by this deployment."
  value       = var.aws_region
}

output "aws_account_id" {
  description = "AWS account ID used for this deployment."
  value       = data.aws_caller_identity.current.account_id
}

output "alb_dns_name" {
  description = "Public DNS name of the Application Load Balancer."
  value       = aws_lb.app.dns_name
}

output "application_url" {
  description = "Application URL. This demo uses HTTP; add ACM and HTTPS for a production domain."
  value       = "http://${aws_lb.app.dns_name}"
}

output "ecr_repository_name" {
  value = aws_ecr_repository.app.name
}

output "ecr_repository_url" {
  value = aws_ecr_repository.app.repository_url
}

output "ecs_cluster_name" {
  value = aws_ecs_cluster.main.name
}

output "ecs_service_name" {
  value = aws_ecs_service.app.name
}

output "ecs_task_family" {
  value = aws_ecs_task_definition.app.family
}

output "alb_name" {
  value = aws_lb.app.name
}

output "github_deploy_role_arn" {
  description = "Add this value as the GitHub Actions repository variable AWS_ROLE_ARN."
  value       = aws_iam_role.github_deploy.arn
}

output "ecs_instance_id" {
  value = aws_instance.ecs.id
}

output "target_group_arn" {
  value = aws_lb_target_group.app.arn
}
