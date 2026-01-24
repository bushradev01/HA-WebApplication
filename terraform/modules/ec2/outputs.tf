output "lb_instance_id" {
  description = "Instance ID of the load balancer"
  value       = aws_instance.lb.id
}

output "lb_public_ip" {
  description = "Public IP of the load balancer"
  value       = aws_instance.lb.public_ip
}

output "lb_private_ip" {
  description = "Private IP of the load balancer"
  value       = aws_instance.lb.private_ip
}

output "web_1_instance_id" {
  description = "Instance ID of web-1"
  value       = aws_instance.web_1.id
}

output "web_1_private_ip" {
  description = "Private IP of web-1"
  value       = aws_instance.web_1.private_ip
}

output "web_1_public_ip" {
  description = "Public IP of web-1 (if enabled)"
  value       = aws_instance.web_1.public_ip
}

output "web_2_instance_id" {
  description = "Instance ID of web-2"
  value       = aws_instance.web_2.id
}

output "web_2_private_ip" {
  description = "Private IP of web-2"
  value       = aws_instance.web_2.private_ip
}

output "web_2_public_ip" {
  description = "Public IP of web-2 (if enabled)"
  value       = aws_instance.web_2.public_ip
}

output "web_3_instance_id" {
  description = "Instance ID of web-3 (backup)"
  value       = aws_instance.web_3.id
}

output "web_3_private_ip" {
  description = "Private IP of web-3 (backup)"
  value       = aws_instance.web_3.private_ip
}

output "web_3_public_ip" {
  description = "Public IP of web-3 (if enabled)"
  value       = aws_instance.web_3.public_ip
}

output "backend_private_ips" {
  description = "List of all backend private IPs"
  value = [
    aws_instance.web_1.private_ip,
    aws_instance.web_2.private_ip,
    aws_instance.web_3.private_ip
  ]
}

output "backend_public_ips" {
  description = "List of all backend public IPs (if enabled)"
  value = [
    aws_instance.web_1.public_ip,
    aws_instance.web_2.public_ip,
    aws_instance.web_3.public_ip
  ]
}