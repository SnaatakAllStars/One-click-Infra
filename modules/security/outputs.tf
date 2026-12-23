output "alb_sg_id" {
  value = aws_security_group.alb.id
}

output "bastion_sg_id" {
  value = aws_security_group.bastion.id
}

output "frontend_sg_id" {
  value = aws_security_group.frontend.id
}

output "backend_sg_ids" {
  value = { for k, sg in aws_security_group.backend : k => sg.id }
}

output "database_sg_ids" {
  value = { for k, sg in aws_security_group.database : k => sg.id }
}
