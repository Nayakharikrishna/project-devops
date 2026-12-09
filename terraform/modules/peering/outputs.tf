output "vpc_peering_connection_id" {
  description = "VPC peering connection ID"
  value       = aws_vpc_peering_connection.main.id
}

output "vpc_peering_status" {
  description = "VPC peering connection status"
  value       = aws_vpc_peering_connection.main.accept_status
}

output "jenkins_to_eks_route_id" {
  description = "Jenkins to EKS route ID"
  value       = aws_route.jenkins_to_eks.id
}

output "eks_to_jenkins_route_id" {
  description = "EKS to Jenkins return route ID"
  value       = aws_route.eks_to_jenkins.id
}

output "eks_api_ingress_rule_id" {
  description = "Security group rule allowing Jenkins access to EKS API"
  value       = aws_vpc_security_group_ingress_rule.jenkins_to_eks_api.id
}
