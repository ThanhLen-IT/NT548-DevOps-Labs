variable "project_name" {
  description = "Prefix used in resource Name tags."
  type        = string
}

variable "vpc_cidr" {
  description = "IPv4 /16 CIDR. The caller validates this input."
  type        = string
}

variable "availability_zone" {
  description = "Use the same Availability Zone for public/private subnets and the future NAT Gateway."
  type        = string
}
