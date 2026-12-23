output "bastion_public_ip" {
  value = aws_instance.bastion.public_ip
}

output "database_private_ips" {
  value = { for k, inst in aws_instance.database : k => inst.private_ip }
}
