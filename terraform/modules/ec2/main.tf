# Load Balancer Instance
resource "aws_instance" "lb" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  key_name                    = var.key_name
  subnet_id                   = var.public_subnet_ids[0]
  vpc_security_group_ids      = [var.lb_security_group_id]
  associate_public_ip_address = true

  tags = {
    Name        = "${var.project_name}-lb-1"
    Project     = var.project_name
    Environment = var.environment
    Role        = "lb"
  }

  user_data = <<-EOF
              #!/bin/bash
              sudo yum update -y
              EOF
}

# Backend Web Server 1 (AZ-a)
resource "aws_instance" "web_1" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  key_name                    = var.key_name
  subnet_id                   = var.private_subnet_ids[0]
  vpc_security_group_ids      = [var.backend_security_group_id]
  associate_public_ip_address = var.enable_public_ip_for_backends

  tags = {
    Name        = "${var.project_name}-web-1"
    Project     = var.project_name
    Environment = var.environment
    Role        = "web"
    BackendType = "primary"
  }

  user_data = <<-EOF
              #!/bin/bash
              sudo yum update -y
              EOF
}

# Backend Web Server 2 (AZ-b)
resource "aws_instance" "web_2" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  key_name                    = var.key_name
  subnet_id                   = var.private_subnet_ids[1]
  vpc_security_group_ids      = [var.backend_security_group_id]
  associate_public_ip_address = var.enable_public_ip_for_backends

  tags = {
    Name        = "${var.project_name}-web-2"
    Project     = var.project_name
    Environment = var.environment
    Role        = "web"
    BackendType = "primary"
  }

  user_data = <<-EOF
              #!/bin/bash
              sudo yum update -y
              EOF
}

# Backend Web Server 3 (Backup)
resource "aws_instance" "web_3" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  key_name                    = var.key_name
  subnet_id                   = var.private_subnet_ids[0]
  vpc_security_group_ids      = [var.backend_security_group_id]
  associate_public_ip_address = var.enable_public_ip_for_backends

  tags = {
    Name        = "${var.project_name}-web-3"
    Project     = var.project_name
    Environment = var.environment
    Role        = "web"
    BackendType = "backup"
  }

  user_data = <<-EOF
              #!/bin/bash
              sudo yum update -y
              EOF
}