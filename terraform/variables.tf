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
