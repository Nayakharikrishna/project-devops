terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"

  assume_role {
    role_arn     = "arn:aws:iam::447267488472:role/DevOpsPulseTerraformRole"
    session_name = "devops-pulse-terraform"
  }
}

locals {
  project_name = "devops-pulse"
  environment  = "dev"
  cluster_name = "devops-pulse-eks"
}

# VPC Module
module "vpc" {
  source = "../../modules/vpc"

  project_name         = local.project_name
  cluster_name         = local.cluster_name
  vpc_cidr             = "10.0.0.0/16"
  availability_zones   = ["us-east-1a", "us-east-1b"]
  public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnet_cidrs = ["10.0.11.0/24", "10.0.12.0/24"]
}

# IAM Module
module "iam" {
  source = "../../modules/iam"

  project_name = local.project_name
}

# EKS Module
module "eks" {
  source = "../../modules/eks"

  cluster_name            = local.cluster_name
  cluster_role_arn        = module.iam.eks_cluster_role_arn
  node_role_arn           = module.iam.eks_node_role_arn
  alb_controller_role_arn = module.iam.alb_controller_role_arn
  kubernetes_version      = "1.33"

  private_subnet_ids = module.vpc.private_subnet_ids

  environment  = local.environment
  project_name = local.project_name

  depends_on = [module.iam]
}

# Security Module
module "security" {
  source = "../../modules/security"

  project_name = local.project_name
  environment  = local.environment
  vpc_id       = module.vpc.vpc_id
}

module "peering" {
  source = "../../modules/peering"

  project_name                  = local.project_name
  environment                   = local.environment
  jenkins_vpc_id                = "vpc-0f10aee535b0f31f1"
  eks_vpc_id                    = module.vpc.vpc_id
  jenkins_route_table_id        = "rtb-065d38878e1422029"
  eks_private_route_table_id    = module.vpc.private_route_table_id
  eks_vpc_cidr                  = "10.0.0.0/16"
  jenkins_private_cidr          = "172.31.21.134/32"
  eks_cluster_security_group_id = module.eks.cluster_security_group_id
}
