variable "project_name" {
  type = string
}

variable "public_subnet_id" {
  description = "Public subnet in the same AZ as private EC2. The caller ensures its IGW is attached."
  type        = string
}
