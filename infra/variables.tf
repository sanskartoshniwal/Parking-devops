variable "aws_region" {
  description = "AWS region assigned to your AWS project/account."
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

variable "github_owner" {
  description = "GitHub account or organization that owns the repository."
  type        = string
  default     = "sanskartoshniwal"
}

variable "github_owner_id" {
  description = "Numeric GitHub owner ID used in the immutable OIDC subject."
  type        = string
}

variable "github_repository" {
  description = "GitHub repository name."
  type        = string
  default     = "Parking-devops"
}

variable "github_repository_id" {
  description = "Numeric GitHub repository ID used in the immutable OIDC subject."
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
