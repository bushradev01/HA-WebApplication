variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "middle-east-1"

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]$", var.aws_region))
    error_message = "AWS region must be in valid format (e.g., us-east-1)"
  }
}

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "ha-webapp"

  validation {
    condition     = length(var.project_name) > 0 && length(var.project_name) <= 32
    error_message = "Project name must be between 1 and 32 characters"
  }
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod"
  }
}

variable "vpc_cidr_block" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr_block, 0))
    error_message = "VPC CIDR block must be a valid CIDR notation"
  }
}

variable "public_subnet_cidr_blocks" {
  description = "List of CIDR blocks for public subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]

  validation {
    condition     = length(var.public_subnet_cidr_blocks) >= 2
    error_message = "At least 2 public subnets are required for high availability"
  }
}

variable "private_subnet_cidr_blocks" {
  description = "List of CIDR blocks for private subnets"
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]

  validation {
    condition     = length(var.private_subnet_cidr_blocks) >= 2
    error_message = "At least 2 private subnets are required for high availability"
  }
}

variable "availability_zones" {
  description = "List of availability zones"
  type        = list(string)
  default     = ["middle-east-1a", "middle-east-1b"]

  validation {
    condition     = length(var.availability_zones) >= 2
    error_message = "At least 2 availability zones are required"
  }
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"

  validation {
    condition     = can(regex("^t[2-3]\\.(micro|small|medium)", var.instance_type))
    error_message = "Instance type must be t2 or t3 family (micro, small, or medium)"
  }
}

variable "ami_id" {
  description = "AMI ID for EC2 instances (Amazon Linux 2023)"
  type        = string

  validation {
    condition     = can(regex("^ami-[a-z0-9]{8,}$", var.ami_id))
    error_message = "AMI ID must be in valid format (ami-xxxxxxxx)"
  }
}

variable "key_name" {
  description = "Name of the SSH key pair for EC2 access"
  type        = string

  validation {
    condition     = length(var.key_name) > 0
    error_message = "SSH key name cannot be empty"
  }
}

variable "my_ip" {
  description = "Your IP address for SSH access (CIDR notation, e.g., 1.2.3.4/32)"
  type        = string

  validation {
    condition     = can(cidrhost(var.my_ip, 0))
    error_message = "IP address must be in valid CIDR notation (e.g., 1.2.3.4/32)"
  }
}

variable "enable_public_ip_for_backends" {
  description = "Enable public IP addresses for backend servers (for testing/development)"
  type        = bool
  default     = true
}