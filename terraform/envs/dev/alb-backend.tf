resource "aws_vpc_security_group_ingress_rule" "alb_to_application" {
  security_group_id            = module.eks.cluster_security_group_id
  referenced_security_group_id = module.security.alb_security_group_id

  description = "Allow ALB traffic to application targets"

  ip_protocol = "tcp"
  from_port   = 8000
  to_port     = 8000

  tags = {
    Name        = "devops-pulse-alb-to-application"
    Project     = local.project_name
    Environment = local.environment
  }
}
