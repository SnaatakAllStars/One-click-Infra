# ALB Security Group
resource "aws_security_group" "alb" {
  name        = "${var.name_prefix}-alb-sg"
  description = "Allow HTTP/HTTPS inbound to ALB"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.name_prefix}-alb-sg"
  }
}

# Bastion Security Group
resource "aws_security_group" "bastion" {
  name        = "${var.name_prefix}-bastion-sg"
  description = "Allow SSH inbound to Bastion"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.bastion_allowed_cidrs
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.name_prefix}-bastion-sg"
  }
}

# Frontend Security Group (Port 3000)
resource "aws_security_group" "frontend" {
  name        = "${var.name_prefix}-frontend-sg"
  description = "Allow traffic from ALB on 3000 and SSH from Bastion"
  vpc_id      = var.vpc_id

  ingress {
    from_port       = 3000
    to_port         = 3000
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  ingress {
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.bastion.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.name_prefix}-frontend-sg"
  }
}

# Backend Microservices Security Groups (8080, 8081, 8082, 8085)
locals {
  backend_ports = {
    employee     = 8080
    attendance   = 8081
    salary       = 8082
    notification = 8085
  }
}

resource "aws_security_group" "backend" {
  for_each    = local.backend_ports
  name        = "${var.name_prefix}-${each.key}-sg"
  description = "Allow ALB on ${each.value} and SSH from Bastion"
  vpc_id      = var.vpc_id

  ingress {
    from_port       = each.value
    to_port         = each.value
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id, aws_security_group.frontend.id]
  }

  ingress {
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.bastion.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.name_prefix}-${each.key}-sg"
  }
}

# Database Security Groups (Redis 6379, ScyllaDB 9042, PostgreSQL 5432)
locals {
  database_ports = {
    redis      = 6379
    scylladb   = 9042
    postgresql = 5432
  }
}

resource "aws_security_group" "database" {
  for_each    = local.database_ports
  name        = "${var.name_prefix}-${each.key}-sg"
  description = "Allow backend/frontend on ${each.value} and SSH from Bastion"
  vpc_id      = var.vpc_id

  ingress {
    from_port = each.value
    to_port   = each.value
    protocol  = "tcp"
    security_groups = concat(
      [aws_security_group.frontend.id],
      [for sg in aws_security_group.backend : sg.id]
    )
  }

  ingress {
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.bastion.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.name_prefix}-${each.key}-sg"
  }
}
