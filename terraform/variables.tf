variable "aws_region" {
  description = "AWS region used by all resources in this deployment."
  type        = string
  default     = "ap-southeast-1"
}

variable "aws_profile" {
  description = "Local AWS profile. Use the credential_process profile described in README.md."
  type        = string
  default     = "nt548-terraform"
}

variable "project_name" {
  description = "Project prefix used in resource names and tags."
  type        = string
  default     = "nt548-lab1-tf"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,31}$", var.project_name))
    error_message = "Use 3-32 lowercase letters, digits or hyphens, starting with a letter."
  }
}

variable "vpc_cidr" {
  description = "IPv4 /16 network. Public and private /24 subnets are derived from it."
  type        = string
  default     = "10.54.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr)) && try(tonumber(split("/", var.vpc_cidr)[1]) == 16, false)
    error_message = "Provide a valid IPv4 /16 CIDR, for example 10.54.0.0/16."
  }
}

variable "allowed_ssh_cidr" {
  description = "Current public IPv4 address allowed to SSH to public EC2, written as x.x.x.x/32."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.allowed_ssh_cidr)) && try(tonumber(split("/", var.allowed_ssh_cidr)[1]) == 32, false)
    error_message = "Use exactly one IPv4 address with /32; 0.0.0.0/0 is not allowed."
  }
}

variable "key_name" {
  description = "Existing EC2 key pair in aws_region. This is its AWS name, not a PEM file path."
  type        = string
  default     = "nt548-lab1-key"

  validation {
    condition     = length(trimspace(var.key_name)) > 0
    error_message = "Provide the name of an existing EC2 key pair."
  }
}

variable "instance_type" {
  description = "Small x86_64 instance type compatible with the Ubuntu AMD64 image."
  type        = string
  default     = "t3.micro"

  validation {
    condition     = contains(["t2.micro", "t3.micro", "t3.small", "t3.medium"], var.instance_type)
    error_message = "Use t2.micro, t3.micro, t3.small or t3.medium for this AMD64 lab."
  }
}
