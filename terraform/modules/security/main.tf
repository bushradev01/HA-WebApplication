# Load Balancer Security Group
resource "aws_security_group" "lb" {
  name        = "${var.project_name}-lb-sg"
  description = "Security group for Nginx Load Balancer"
  vpc_id      = var.vpc_id

  tags = {
    Name        = "${var.project_name}-lb-sg"
    Project     = var.project_name
    Environment = var.environment
    Role        = "load-balancer"
  }
}

# Load Balancer Security Group Rules - Ingress
resource "aws_security_group_rule" "lb_ssh" {
  type              = "ingress"
  from_port         = 22
  to_port           = 22
  protocol          = "tcp"
  cidr_blocks       = [var.my_ip]
  security_group_id = aws_security_group.lb.id
  description       = "SSH access from admin IP"
}

resource "aws_security_group_rule" "lb_http" {
  type              = "ingress"
  from_port         = 80
  to_port           = 80
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
  security_group_id = aws_security_group.lb.id
  description       = "HTTP access from anywhere"
}

resource "aws_security_group_rule" "lb_https" {
  type              = "ingress"
  from_port         = 443
  to_port           = 443
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
  security_group_id = aws_security_group.lb.id
  description       = "HTTPS access from anywhere"
}

# Load Balancer Security Group Rules - Egress
resource "aws_security_group_rule" "lb_egress_all" {
  type              = "egress"
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  cidr_blocks       = ["0.0.0.0/0"]
  security_group_id = aws_security_group.lb.id
  description       = "Allow all outbound traffic"
}

# Backend Security Group
resource "aws_security_group" "backend" {
  name        = "${var.project_name}-backend-sg"
  description = "Security group for backend web servers"
  vpc_id      = var.vpc_id

  tags = {
    Name        = "${var.project_name}-backend-sg"
    Project     = var.project_name
    Environment = var.environment
    Role        = "backend"
  }
}

# Backend Security Group Rules - Ingress
resource "aws_security_group_rule" "backend_ssh" {
  type              = "ingress"
  from_port         = 22
  to_port           = 22
  protocol          = "tcp"
  cidr_blocks       = [var.my_ip]
  security_group_id = aws_security_group.backend.id
  description       = "SSH access from admin IP"
}

resource "aws_security_group_rule" "backend_http_from_lb" {
  type                     = "ingress"
  from_port                = 80
  to_port                  = 80
  protocol                 = "tcp"
  source_security_group_id = aws_security_group.lb.id
  security_group_id        = aws_security_group.backend.id
  description              = "HTTP access from Load Balancer only"
}

# Backend Security Group Rules - Egress
resource "aws_security_group_rule" "backend_egress_all" {
  type              = "egress"
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  cidr_blocks       = ["0.0.0.0/0"]
  security_group_id = aws_security_group.backend.id
  description       = "Allow all outbound traffic"
}