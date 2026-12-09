variable "project_name" {
  description = "Project name used for resource naming and tagging"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID where the ALB security group will be created"
  type        = string
}

variable "environment" {
  description = "Deployment environment"
  type        = string
}
