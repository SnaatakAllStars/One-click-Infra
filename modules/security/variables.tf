variable "name_prefix" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "bastion_allowed_cidrs" {
  description = "CIDRs allowed to SSH into the bastion host"
  type        = list(string)
}
