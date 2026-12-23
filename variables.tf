variable "aws_region" {
  type    = string
  default = "ap-south-1"
}

variable "environment" {
  type    = string
  default = "dev"
}

variable "project_name" {
  type    = string
  default = "otms"
}

variable "application_name" {
  type    = string
  default = "ot-microservices"
}

variable "owner" {
  type    = string
  default = "Allstar"
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/22"
}

variable "azs" {
  type    = list(string)
  default = ["ap-south-1a", "ap-south-1b"]
}

variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.0.0/27", "10.0.0.32/27"]
}

variable "frontend_subnet_cidr" {
  type    = string
  default = "10.0.0.64/27"
}

variable "backend_subnet_cidr" {
  type    = string
  default = "10.0.1.0/25"
}

variable "database_subnet_cidr" {
  type    = string
  default = "10.0.2.0/27"
}

variable "bastion_allowed_cidrs" {
  description = "CIDRs allowed to SSH into Bastion (e.g. Jenkins 192.168.8.210/32 or your IP)"
  type        = list(string)
  default     = ["192.168.8.210/32"]
}

variable "key_name" {
  description = "Existing EC2 Key Pair name in ap-south-1"
  type        = string
}

variable "os_type" {
  description = "OS for all EC2 instances: 'ubuntu' or 'redhat'"
  type        = string
  default     = "ubuntu"
}

variable "hosted_zone_id" {
  description = "Route 53 Hosted Zone ID (optional)"
  type        = string
  default     = ""
}

variable "record_name" {
  description = "Route 53 DNS record name (optional)"
  type        = string
  default     = ""
}
