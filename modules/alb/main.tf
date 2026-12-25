resource "aws_lb" "this" {
  name               = "${var.name_prefix}-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [var.alb_sg_id]
  subnets            = var.public_subnet_ids

  tags = {
    Name = "${var.name_prefix}-alb"
  }
}

locals {
  target_groups = {
    frontend = {
      port = 3000
      path = "/"
    }
    employee = {
      port = 8080
      path = "/api/employee/*"
    }
    attendance = {
      port              = 8081
      path              = "/api/v1/attendance/*"
      health_check_path = "/api/v1/attendance/health"
    }
    salary = {
      port = 8082
      path = "/api/salary/*"
    }
    notification = {
      port = 8085
      path = "/api/notification/*"
    }
  }
}

resource "aws_lb_target_group" "this" {
  for_each = local.target_groups
  name     = "${var.name_prefix}-${each.key}-tg"
  port     = each.value.port
  protocol = "HTTP"
  vpc_id   = var.vpc_id

  health_check {
    path                = lookup(each.value, "health_check_path", "/")
    healthy_threshold   = 2
    unhealthy_threshold = 3
    timeout             = 5
    interval            = 30
    matcher             = "200-399"
  }

  tags = {
    Name = "${var.name_prefix}-${each.key}-tg"
  }
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.this["frontend"].arn
  }
}

resource "aws_lb_listener_rule" "backend" {
  for_each = { for k, v in local.target_groups : k => v if k != "frontend" }

  listener_arn = aws_lb_listener.http.arn

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.this[each.key].arn
  }

  condition {
    path_pattern {
      values = [each.value.path]
    }
  }
}
