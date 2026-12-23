output "fqdn" {
  value = length(aws_route53_record.alb) > 0 ? aws_route53_record.alb[0].fqdn : null
}
