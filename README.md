# Premium Parking – ECS on EC2 CI/CD Assignment

This demo builds a small static parking dashboard into an Nginx container, validates and scans the image in GitHub Actions, pushes the exact scanned image to Amazon ECR, and deploys it to Amazon ECS using the EC2 launch type behind an Application Load Balancer.

## Architecture

```text
GitHub push to main
        |
        v
GitHub Actions
  - validate source files
  - terraform fmt + validate
  - build Docker image
  - smoke test container
  - Trivy image scan (CRITICAL gate)
        |
        v
GitHub Actions artifact (exact scanned image)
        |
        v
GitHub OIDC -> restricted IAM deployment role
        |
        v
Amazon ECR (immutable tag = Git commit SHA)
        |
        v
ECS service (EC2 capacity, bridge network mode)
        |
        v
ALB -> ECS container host dynamic port -> Nginx on port 80
```

Terraform manages the AWS infrastructure. The GitHub Actions workflow owns the application image and ECS task-definition revision after initial provisioning.

## Important design and cost notes

- The demo uses one small EC2 container instance and one ECS task. It is **not highly available**; the EC2 instance is a single point of failure.
- The ALB spans two public subnets because an internet-facing ALB requires subnets in at least two Availability Zones. The ECS EC2 instance is in one public subnet to avoid a NAT Gateway for this short-lived demo.
- There is no NAT Gateway, RDS database, Route 53 hosted zone, custom domain, or HTTPS listener in this demo.
- The ALB listener is HTTP only. For production, add an ACM certificate and HTTPS listener, use private ECS subnets, and design multi-AZ compute capacity.
- EC2, EBS, public IPv4, ALB/LCU usage and CloudWatch Logs can consume AWS Free Plan allowance/credits. **Do not assume these resources are free.** Review the AWS Free Plan service limits and cost/credit screen before applying. Do not upgrade the account to a paid plan for this assignment.
- Keep the resources only while testing/recording. Run `terraform destroy` when finished, after confirming the public app is no longer required.
- Terraform state is local in this assessment and is ignored by Git. Keep the state file on the same secured machine and do not delete it while the infrastructure exists. A production team should use a private, versioned and locked remote backend.
- GitHub Actions uses OIDC temporary credentials. Do not add AWS access keys to GitHub Secrets.

## Prerequisites

- AWS CLI configured locally with your `deploy-user` credentials.
- Terraform 1.6 or later.
- Git, Docker and Python 3 on your workstation.
- A GitHub repository named `sanskartoshniwal/Parking-devops`, default branch `main`.
- AWS IAM permissions to create the resources in `infra/`, including the GitHub OIDC provider and role. If your `deploy-user` lacks these permissions, ask the account administrator to grant the necessary permissions; do not use root access keys.

## 1. Verify AWS identity and region

```bash
aws sts get-caller-identity
aws configure get region
terraform version
```

Use the region returned by `aws configure get region` in `infra/terraform.tfvars`. The account's project region must be used; do not assume Mumbai or Sydney without checking.

## 2. Get immutable GitHub repository identifiers

This repository was created after 15 July 2026. GitHub's default OIDC subject for newly created repositories includes immutable owner and repository IDs. Retrieve them:

```bash
curl -fsSL https://api.github.com/repos/sanskartoshniwal/Parking-devops \
  | python3 -c 'import json,sys; d=json.load(sys.stdin); print("github_owner_id = \"" + str(d["owner"]["id"]) + "\""); print("github_repository_id = \"" + str(d["id"]) + "\"")'
```

The expected subject format is:

```text
repo:sanskartoshniwal@OWNER_ID/Parking-devops@REPOSITORY_ID:ref:refs/heads/main
```

Do not replace this with a broad wildcard. Source: GitHub OIDC documentation: https://docs.github.com/en/actions/reference/security/oidc

## 3. Configure Terraform variables

```bash
cd infra
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`:

- Set `aws_region` to the region configured for your AWS project.
- Set `github_owner_id` and `github_repository_id` to the numeric values from Step 2.
- Keep the repository name and branch as shown unless you intentionally changed them.

`terraform.tfvars` is ignored by Git. Do not commit it.

## 4. Review and provision infrastructure

From the `infra/` directory:

```bash
terraform init
terraform fmt -recursive
terraform validate
terraform plan -out=tfplan
```

Commit the generated `infra/.terraform.lock.hcl` to Git so the provider version and checksums are reproducible. Do not commit `terraform.tfvars` or any state/plan files.

Review the plan carefully. It creates a VPC, two public subnets, an Internet Gateway, security groups, an ALB, one EC2 instance, ECS cluster/service/task definition, ECR repository, CloudWatch log group, IAM roles and GitHub OIDC trust.

Only if the plan matches your expected resources and your account's Free Plan limits/credits, apply it:

```bash
terraform apply tfplan
```

The ECS service is created with desired count `0`. This is intentional: the first GitHub Actions deployment publishes the first app image and then scales the service to one task. This avoids an initial failed image pull from an empty ECR repository.

If Terraform reports that `token.actions.githubusercontent.com` already exists, do not delete it. Import the existing provider into this state (replace the account ID):

```bash
terraform import aws_iam_openid_connect_provider.github \
  arn:aws:iam::<AWS_ACCOUNT_ID>:oidc-provider/token.actions.githubusercontent.com
```

Then run `terraform plan` again.

## 5. Configure GitHub Actions repository variables

In GitHub, open **Settings → Secrets and variables → Actions → Variables → New repository variable**. Add these variables from Terraform outputs:

| Variable name | Value |
|---|---|
| `AWS_REGION` | `terraform output -raw aws_region` |
| `AWS_ACCOUNT_ID` | `terraform output -raw aws_account_id` |
| `AWS_ROLE_ARN` | `terraform output -raw github_deploy_role_arn` |

The following names are intentionally fixed in the workflow and Terraform:

- ECR repository: `parking-dashboard`
- ECS cluster: `parking-demo-cluster`
- ECS service: `parking-demo-service`
- ECS task family: `parking-demo-task`
- ALB name: `parking-demo-alb`

These values are resource identifiers, not credentials, so repository variables are suitable. Never create AWS access-key secrets for this workflow.

## 6. Commit the files and trigger deployment

Copy the project files into the root of your existing GitHub repository, replacing the existing `.github/workflows/ci.yml` and `Dockerfile` with these versions. Keep the existing four application files in the repository root.

Before committing, run locally:

```bash
bash tests/validate.sh
docker build -t parking-dashboard:local .
```

Then:

```bash
git add .
git commit -m "feat: provision ECS infrastructure and add automated deployment"
git push origin main
```

A push to `main` runs the CI job. Only after tests, Terraform validation, Docker smoke test and Trivy scan succeed does the deploy job request an OIDC token, push the scanned image to ECR, register a new ECS task-definition revision, update the ECS service, wait for service stability and smoke-test the ALB URL.

The workflow uploads the exact image that passed CI as a short-lived GitHub Actions artifact. It does not rebuild a different image in the deploy job.

## 7. Verify the deployment

```bash
cd infra
terraform output -raw application_url
```

Open the URL. Check the ECS service in the AWS Console and verify the task is `RUNNING` and the ALB target is `healthy`.

You can also check with AWS CLI:

```bash
aws ecs describe-services \
  --cluster parking-demo-cluster \
  --services parking-demo-service \
  --query 'services[0].{desired:desiredCount,running:runningCount,pending:pendingCount,taskDefinition:taskDefinition}'
```

```bash
aws elbv2 describe-target-health \
  --target-group-arn "$(cd infra && terraform output -raw target_group_arn)"
```

## 8. Terraform state and cleanup

The default Terraform backend is local. `terraform.tfstate` and `terraform.tfstate.backup` must never be committed to Git. The `.gitignore` excludes them. Keep the file securely on the machine that manages this demo. Do not copy it into a public or private repository.

When the assignment recording is complete, destroy the resources to stop ongoing usage:

```bash
cd infra
terraform destroy
```

Review the destroy plan before confirming. The ECR repository is configured with `force_delete = true`, so Terraform can remove its images when deleting the repository.
