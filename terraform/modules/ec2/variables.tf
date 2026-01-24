variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
}

variable "ami_id" {
  description = "AMI ID for EC2 instances"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t2.micro"
}

variable "key_name" {
  description = "Name of the SSH key pair"
  type        = string
}

variable "public_subnet_ids" {
  description = "List of public subnet IDs"
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs"
  type        = list(string)
}

variable "lb_security_group_id" {
  description = "Security group ID for load balancer"
  type        = string
}

variable "backend_security_group_id" {
  description = "Security group ID for backend servers"
  type        = string
}

variable "enable_public_ip_for_backends" {
  description = "Enable public IP for backend instances (needed for direct SSH and Ansible)"
  type        = bool
  default     = true
}