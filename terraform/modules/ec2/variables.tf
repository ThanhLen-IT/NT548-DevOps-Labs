variable "project_name" {
  type = string
}

variable "ami_id" {
  description = "Ubuntu Server 24.04 AMD64 image resolved in the selected region."
  type        = string
}

variable "key_name" {
  type = string
}

variable "instance_type" {
  type = string
}

variable "public_subnet_id" {
  type = string
}

variable "private_subnet_id" {
  type = string
}

variable "public_security_group_id" {
  type = string
}

variable "private_security_group_id" {
  type = string
}
