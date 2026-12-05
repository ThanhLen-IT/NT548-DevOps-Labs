output "vpc_id" {
  description = "VPC identifier."
  value       = module.vpc.vpc_id
}

output "public_subnet_id" {
  description = "Public subnet identifier, reserved for public EC2 and NAT Gateway."
  value       = module.vpc.public_subnet_id
}

output "private_subnet_id" {
  description = "Private subnet identifier, reserved for private EC2."
  value       = module.vpc.private_subnet_id
}

output "internet_gateway_id" {
  description = "Internet Gateway attached to the VPC."
  value       = module.vpc.internet_gateway_id
}

output "default_security_group_id" {
  description = "Default VPC security group, managed with no ingress or egress rules."
  value       = module.vpc.default_security_group_id
}

output "network_config" {
  description = "Network configuration for review and offline testing."
  value       = module.vpc.network_config
}
