variable "project_name" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "allowed_ssh_cidr" {
  description = "Exactly one IPv4 /32 may SSH to public EC2."
  type        = string
}
