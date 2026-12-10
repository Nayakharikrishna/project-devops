# AWS Load Balancer Controller IAM Role
resource "aws_iam_role" "alb_controller" {
  name = "${var.project_name}-alb-controller-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "pods.eks.amazonaws.com"
      }
      Action = [
        "sts:AssumeRole",
        "sts:TagSession"
      ]
      Condition = {
        StringEquals = {
          "aws:RequestTag/eks-cluster-name"           = "${var.project_name}-eks"
          "aws:RequestTag/kubernetes-namespace"       = "kube-system"
          "aws:RequestTag/kubernetes-service-account" = "aws-load-balancer-controller"
        }
      }
    }]
  })

  tags = {
    Name    = "${var.project_name}-alb-controller-role"
    Project = var.project_name
  }
}

# AWS Load Balancer Controller IAM Policy
resource "aws_iam_policy" "alb_controller" {
  name        = "${var.project_name}-alb-controller-policy"
  description = "AWS Load Balancer Controller permissions"

  policy = file("${path.module}/policies/alb-controller-policy.json")

  tags = {
    Name    = "${var.project_name}-alb-controller-policy"
    Project = var.project_name
  }
}

# Attach Controller Policy to Dedicated IAM Role
resource "aws_iam_role_policy_attachment" "alb_controller" {
  role       = aws_iam_role.alb_controller.name
  policy_arn = aws_iam_policy.alb_controller.arn
}
