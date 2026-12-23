output "vpc_id" {
  value = module.vpc.vpc_id
}

output "alb_dns_name" {
  value = module.alb.alb_dns_name
}

output "route53_fqdn" {
  value = module.route53.fqdn
}

output "bastion_public_ip" {
  value = module.compute.bastion_public_ip
}

output "database_private_ips" {
  value = module.compute.database_private_ips
}
