output "lb_security_group_id" {
  description = "ID of the Load Balancer security group"
  value       = aws_security_group.lb.id
}

output "backend_security_group_id" {
  description = "ID of the Backend security group"
  value       = aws_security_group.backend.id
}

output "lb_security_group_name" {
  description = "Name of the Load Balancer security group"
  value       = aws_security_group.lb.name
}

output "backend_security_group_name" {
  description = "Name of the Backend security group"
  value       = aws_security_group.backend.name
}