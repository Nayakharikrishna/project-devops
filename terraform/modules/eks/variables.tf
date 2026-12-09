variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "cluster_role_arn" {
  description = "IAM role ARN for the EKS cluster"
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes version for EKS"
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnet IDs for EKS control plane networking"
  type        = list(string)
}

variable "environment" {
  description = "Deployment environment"
  type        = string
}

variable "project_name" {
  description = "Project name for resource tagging"
  type        = string
}
variable "node_role_arn" {
  description = "IAM role ARN for EKS worker nodes"
  type        = string
}
