variable "project_name" {
  description = "Project name"
  type        = string
}

variable "environment" {
  description = "Deployment environment"
  type        = string
}

variable "jenkins_vpc_id" {
  description = "Existing Jenkins VPC ID"
  type        = string
}

variable "eks_vpc_id" {
  description = "EKS VPC ID"
  type        = string
}

variable "jenkins_route_table_id" {
  description = "Route table used by Jenkins subnet"
  type        = string
}

variable "eks_private_route_table_id" {
  description = "EKS private subnet route table ID"
  type        = string
}

variable "eks_vpc_cidr" {
  description = "CIDR block of the EKS VPC"
  type        = string
}

variable "jenkins_private_cidr" {
  description = "Jenkins private IP in CIDR notation"
  type        = string
}

variable "eks_cluster_security_group_id" {
  description = "EKS cluster security group ID"
  type        = string
}
