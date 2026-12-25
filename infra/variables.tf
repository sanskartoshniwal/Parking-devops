variable "aws_region" {
  description = "AWS region assigned to your AWS project/account. Confirm with: aws configure get region"
  type        = string
}

variable "project_name" {
  description = "Short project prefix used in AWS resource names."
  type        = string
  default     = "parking-demo"
}

variable "vpc_cidr" {
  description = "CIDR range for the demo VPC."
  type        = string
  default     = "10.42.0.0/16"
}

variable "ecs_instance_type" {
  description = "Small EC2 instance for the ECS cluster. Confirm account/region eligibility before apply."
  type        = string
  default     = "t3.micro"
}

variable "root_volume_size" {
  description = "Encrypted root EBS volume size in GiB."
  type        = number
  default     = 8
}

variable "github_owner" {
  description = "GitHub account or organization that owns the repository."
  type        = string
  default     = "sanskartoshniwal"
}

variable "github_owner_id" {
  description = "Numeric GitHub owner ID. Required for immutable GitHub OIDC subject claims."
  type        = string
}

variable "github_repository" {
  description = "GitHub repository name (case-sensitive as displayed by GitHub)."
  type        = string
  default     = "Parking-devops"
}

variable "github_repository_id" {
  description = "Numeric GitHub repository ID. Required for immutable GitHub OIDC subject claims."
  type        = string
}

variable "github_branch" {
  description = "Only this branch can assume the deployment role."
  type        = string
  default     = "main"
}

variable "common_tags" {
  description = "Tags applied to supported resources."
  type        = map(string)
  default = {
    Project     = "PremiumParkingAssignment"
    ManagedBy   = "Terraform"
    Environment = "demo"
  }
}
