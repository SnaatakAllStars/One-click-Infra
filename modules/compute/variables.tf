variable "name_prefix" {
  type = string
}

variable "key_name" {
  description = "EC2 Key Pair name for SSH access"
  type        = string
}

variable "ami_id" {
  description = "Optional AMI ID override; if empty, uses os_type / instance_os_overrides"
  type        = string
  default     = ""
}

variable "os_type" {
  description = "OS for all EC2 instances: 'ubuntu' or 'redhat'"
  type        = string
  default     = "ubuntu"

  validation {
    condition     = contains(["ubuntu", "redhat"], var.os_type)
    error_message = "os_type must be either 'ubuntu' or 'redhat'."
  }
}

variable "instance_type_bastion" {
  type    = string
  default = "t3.micro"
}

variable "instance_type_app" {
  type    = string
  default = "t3.micro"
}

variable "instance_type_db" {
  type    = string
  default = "t3.micro"
}

variable "public_a_subnet_id" {
  type = string
}

variable "frontend_subnet_ids" {
  type = list(string)
}

variable "backend_subnet_ids" {
  type = list(string)
}

variable "database_subnet_id" {
  type = string
}

variable "bastion_sg_id" {
  type = string
}

variable "frontend_sg_id" {
  type = string
}

variable "backend_sg_ids" {
  type = map(string)
}

variable "database_sg_ids" {
  type = map(string)
}

variable "target_group_arns" {
  type = map(string)
}
