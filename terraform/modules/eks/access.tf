resource "aws_eks_access_entry" "jenkins_cd" {
  cluster_name      = aws_eks_cluster.main.name
  principal_arn     = "arn:aws:iam::447267488472:role/DevOpsPulseCDRole"
  type              = "STANDARD"
  kubernetes_groups = ["devops-pulse-deployers"]

  tags = {
    Name        = "${var.project_name}-cd-access"
    Project     = var.project_name
    Environment = var.environment
  }
}
