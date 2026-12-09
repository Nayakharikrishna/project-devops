resource "aws_vpc_peering_connection" "main" {
  vpc_id      = var.jenkins_vpc_id
  peer_vpc_id = var.eks_vpc_id
  auto_accept = true

  tags = {
    Name        = "${var.project_name}-jenkins-eks-peering"
    Project     = var.project_name
    Environment = var.environment
  }
}

resource "aws_vpc_peering_connection_options" "main" {
  vpc_peering_connection_id = aws_vpc_peering_connection.main.id

  requester {
    allow_remote_vpc_dns_resolution = true
  }

  accepter {
    allow_remote_vpc_dns_resolution = true
  }
}

resource "aws_route" "jenkins_to_eks" {
  route_table_id            = var.jenkins_route_table_id
  destination_cidr_block    = var.eks_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.main.id
}

resource "aws_route" "eks_to_jenkins" {
  route_table_id            = var.eks_private_route_table_id
  destination_cidr_block    = var.jenkins_private_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.main.id
}

resource "aws_vpc_security_group_ingress_rule" "jenkins_to_eks_api" {
  security_group_id = var.eks_cluster_security_group_id
  description       = "Allow Jenkins access to private EKS API"

  cidr_ipv4   = var.jenkins_private_cidr
  from_port   = 443
  to_port     = 443
  ip_protocol = "tcp"
}
