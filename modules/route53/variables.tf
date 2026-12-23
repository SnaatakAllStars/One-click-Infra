variable "hosted_zone_id" {
  description = "Route 53 Hosted Zone ID (leave empty to skip Route 53 record creation)"
  type        = string
  default     = ""
}

variable "record_name" {
  description = "DNS record name (e.g. dev.otms.example.com)"
  type        = string
  default     = ""
}

variable "alb_dns_name" {
  type = string
}

variable "alb_zone_id" {
  type = string
}
