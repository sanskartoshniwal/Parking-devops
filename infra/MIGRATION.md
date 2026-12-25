# Parking-devops: EC2 ECS to Fargate review patch

This bundle contains complete replacement files for the existing repository. It does not apply Terraform or modify AWS resources by itself.

## Included replacements

- `.gitignore` (new at repository root)
- `.github/workflows/ci.yml` (replaces the CI-only workflow with CI plus Fargate deployment)
- `infra/main.tf`
- `infra/variables.tf`
- `infra/security.tf`
- `infra/alb.tf`
- `infra/ecs.tf`
- `infra/ecr.tf`
- `infra/iam.tf`
- `infra/outputs.tf`
- `infra/terraform.tfvars.example`

## Remove this EC2-only file

Delete `infra/compute.tf`. It provisions the ECS EC2 host and is no longer needed for Fargate.

## Before Terraform apply

1. Back up the current local Terraform state (`infra/terraform.tfstate`) securely. Do not commit it.
2. Keep the current state in the same local working directory. Do not run `terraform init -reconfigure`, `terraform state rm`, or delete the state during this migration.
3. Copy the replacement files into the existing repository, then remove `infra/compute.tf`.
4. Ensure `infra/terraform.tfvars` remains local and contains the correct AWS region and GitHub immutable IDs. Do not overwrite it with the example file.
5. Remove the already tracked binary plan file from Git:

   `git rm --cached infra/tfplan`

   The command leaves your local file in place; the new `.gitignore` will keep it out of future commits. If you do not need it locally, delete it as well.
6. Run `terraform fmt -recursive`, `terraform validate`, and `terraform plan -out=tfplan` from `infra/`.
7. Read the plan carefully. It should remove EC2-specific resources, replace the target group with an IP target group, and configure the ECS service/task definition for Fargate. Do not apply if Terraform proposes deleting the VPC, ALB, ECR repository, or IAM OIDC provider unexpectedly.
8. If Terraform reports that the GitHub OIDC provider already exists but is not tracked in this state, import it rather than trying to create a duplicate. Confirm the provider ARN first.
9. Apply only after reviewing the plan.

## GitHub repository variables required for deployment

After the Fargate infrastructure has applied, set these repository Actions variables under Settings -> Secrets and variables -> Actions -> Variables:

- `AWS_REGION`: value of `terraform output -raw aws_region`
- `AWS_ROLE_ARN`: value of `terraform output -raw github_deploy_role_arn`
- `ECR_REPOSITORY`: value of `terraform output -raw ecr_repository_url`
- `ECS_CLUSTER`: value of `terraform output -raw ecs_cluster_name`
- `ECS_SERVICE`: value of `terraform output -raw ecs_service_name`
- `ECS_TASK_FAMILY`: value of `terraform output -raw ecs_task_family`
- `ALB_NAME`: value of `terraform output -raw alb_name`

These are configuration values, not access keys. No permanent AWS access key should be added to GitHub.

## Deployment behavior

- Pull requests run validation, Docker build, smoke test and Trivy scan only.
- Pushes to `main` run the same CI stages, then assume the deployment role with GitHub OIDC, push the commit-SHA image to ECR, register a new task definition, update the ECS Fargate service to one task, wait for stability, and check the ALB health endpoint.
- Terraform ignores changes to ECS `desired_count` and `task_definition` after initial creation so application deployments remain owned by GitHub Actions.

## Important constraints

- The Fargate task uses public subnets with a public IP because this low-cost demo does not create a NAT Gateway. The task security group permits inbound port 80 only from the ALB security group.
- This demo uses HTTP. Use ACM and an HTTPS listener for production.
- `force_delete = false` protects ECR images from accidental repository deletion. Empty the ECR repository before `terraform destroy` if required.
- An ALB, Fargate tasks, public IPv4 addresses, ECR storage and CloudWatch Logs can consume AWS credits. Verify account limits and monitor spend. Destroy the demo infrastructure after the assessment.
- The Terraform plan file previously committed to the public repository is removed from the current Git branch by `git rm --cached`. If it contained credentials, rotate those credentials and remove the sensitive blob from Git history as well.
