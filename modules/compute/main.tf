data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

data "aws_ami" "rhel" {
  most_recent = true
  owners      = ["309956199498"] # Red Hat

  filter {
    name   = "name"
    values = ["RHEL-9.*_HVM-*-x86_64-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

locals {
  ami_by_os = {
    ubuntu = data.aws_ami.ubuntu.id
    redhat = data.aws_ami.rhel.id
  }
  ami_id = var.ami_id != "" ? var.ami_id : local.ami_by_os[var.os_type]

  asg_services = {
    frontend = {
      subnet_ids = var.frontend_subnet_ids
      sg_id      = var.frontend_sg_id
      tg_arn     = var.target_group_arns["frontend"]
    }
    employee = {
      subnet_ids = var.backend_subnet_ids
      sg_id      = var.backend_sg_ids["employee"]
      tg_arn     = var.target_group_arns["employee"]
    }
    attendance = {
      subnet_ids = var.backend_subnet_ids
      sg_id      = var.backend_sg_ids["attendance"]
      tg_arn     = var.target_group_arns["attendance"]
    }
    salary = {
      subnet_ids = var.backend_subnet_ids
      sg_id      = var.backend_sg_ids["salary"]
      tg_arn     = var.target_group_arns["salary"]
    }
    notification = {
      subnet_ids = var.backend_subnet_ids
      sg_id      = var.backend_sg_ids["notification"]
      tg_arn     = var.target_group_arns["notification"]
    }
  }

  db_instances = ["redis", "scylladb", "postgresql"]
}

# Bastion Host (dev-otms-bastion)
resource "aws_instance" "bastion" {
  ami                         = local.ami_id
  instance_type               = var.instance_type_bastion
  subnet_id                   = var.public_a_subnet_id
  vpc_security_group_ids      = [var.bastion_sg_id]
  key_name                    = var.key_name
  associate_public_ip_address = true

  tags = {
    Name    = "${var.name_prefix}-bastion-ec2"
    Service = "bastion"
  }
}

# Launch Templates & Auto Scaling Groups (Frontend & Backend Microservices)
resource "aws_launch_template" "this" {
  for_each      = local.asg_services
  name_prefix   = "${var.name_prefix}-${each.key}-"
  image_id      = local.ami_id
  instance_type = var.instance_type_app
  key_name      = var.key_name

  vpc_security_group_ids = [each.value.sg_id]

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name    = "${var.name_prefix}-${each.key}-ec2"
      Service = each.key
    }
  }
}

resource "aws_autoscaling_group" "this" {
  for_each            = local.asg_services
  name                = "${var.name_prefix}-${each.key}-asg"
  desired_capacity    = 1
  max_size            = 2
  min_size            = 1
  vpc_zone_identifier = each.value.subnet_ids
  target_group_arns   = [each.value.tg_arn]
  health_check_type   = "ELB"

  launch_template {
    id      = aws_launch_template.this[each.key].id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "${var.name_prefix}-${each.key}-ec2"
    propagate_at_launch = true
  }

  tag {
    key                 = "Service"
    value               = each.key
    propagate_at_launch = true
  }
}

# Database EC2 Instances (Redis, ScyllaDB, PostgreSQL)
resource "aws_instance" "database" {
  for_each               = toset(local.db_instances)
  ami                    = local.ami_id
  instance_type          = var.instance_type_db
  subnet_id              = var.database_subnet_id
  vpc_security_group_ids = [var.database_sg_ids[each.key]]
  key_name               = var.key_name

  tags = {
    Name    = "${var.name_prefix}-${each.key}-ec2"
    Service = each.key
  }
}
