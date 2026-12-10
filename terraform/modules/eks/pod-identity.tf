resource "aws_eks_pod_identity_association" "alb_controller" {
  cluster_name    = aws_eks_cluster.main.name
  namespace       = "kube-system"
  service_account = "aws-load-balancer-controller"
  role_arn        = var.alb_controller_role_arn

  depends_on = [
    aws_eks_addon.pod_identity_agent
  ]

  tags = {
    Name        = "${var.project_name}-alb-controller-identity"
    Project     = var.project_name
    Environment = var.environment
  }
}
