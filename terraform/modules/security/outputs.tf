output "alb_security_group_id" {
  description = "Security group ID for the Application Load Balancer"
  value       = aws_security_group.alb.id
}

output "alb_security_group_arn" {
  description = "Security group ARN for the Application Load Balancer"
  value       = aws_security_group.alb.arn
}
