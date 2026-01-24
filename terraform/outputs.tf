# Network Outputs
output "vpc_id" {
  description = "ID of the VPC"
  value       = module.network.vpc_id
}

output "availability_zones" {
  description = "Availability zones used"
  value       = module.network.availability_zones
}

# Load Balancer Outputs
output "lb_public_ip" {
  description = "Public IP of the Load Balancer"
  value       = module.ec2.lb_public_ip
}

output "lb_private_ip" {
  description = "Private IP of the Load Balancer"
  value       = module.ec2.lb_private_ip
}

output "lb_url_http" {
  description = "HTTP URL for the Load Balancer"
  value       = "http://${module.ec2.lb_public_ip}"
}

output "lb_url_https" {
  description = "HTTPS URL for the Load Balancer"
  value       = "https://${module.ec2.lb_public_ip}"
}

# Backend Outputs
output "web_1_private_ip" {
  description = "Private IP of web-1"
  value       = module.ec2.web_1_private_ip
}

output "web_1_public_ip" {
  description = "Public IP of web-1"
  value       = module.ec2.web_1_public_ip
}

output "web_2_private_ip" {
  description = "Private IP of web-2"
  value       = module.ec2.web_2_private_ip
}

output "web_2_public_ip" {
  description = "Public IP of web-2"
  value       = module.ec2.web_2_public_ip
}

output "web_3_private_ip" {
  description = "Private IP of web-3 (backup)"
  value       = module.ec2.web_3_private_ip
}

output "web_3_public_ip" {
  description = "Public IP of web-3 (backup)"
  value       = module.ec2.web_3_public_ip
}

output "backend_private_ips" {
  description = "List of all backend private IPs for Nginx upstream config"
  value       = module.ec2.backend_private_ips
}

output "backend_public_ips" {
  description = "List of all backend public IPs"
  value       = module.ec2.backend_public_ips
}

# SSH Commands
output "ssh_commands" {
  description = "SSH commands to connect to instances"
  value = {
    lb    = "ssh -i ~/.ssh/${var.key_name}.pem ec2-user@${module.ec2.lb_public_ip}"
    web_1 = "ssh -i ~/.ssh/${var.key_name}.pem ec2-user@${module.ec2.web_1_public_ip}"
    web_2 = "ssh -i ~/.ssh/${var.key_name}.pem ec2-user@${module.ec2.web_2_public_ip}"
    web_3 = "ssh -i ~/.ssh/${var.key_name}.pem ec2-user@${module.ec2.web_3_public_ip}"
  }
}

# Ansible Inventory Helper
output "ansible_inventory_info" {
  description = "Information for Ansible inventory file"
  value = {
    lb_host             = module.ec2.lb_public_ip
    web_1_host          = module.ec2.web_1_public_ip
    web_2_host          = module.ec2.web_2_public_ip
    web_3_host          = module.ec2.web_3_public_ip
    backend_private_ips = join(",", module.ec2.backend_private_ips)
  }
}