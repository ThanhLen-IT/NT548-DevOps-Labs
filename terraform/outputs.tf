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

output "nat_gateway_id" {
  value = module.nat_gateway.nat_gateway_id
}

output "nat_public_ip" {
  description = "Private EC2's expected public source address when reaching the Internet through NAT."
  value       = module.nat_gateway.public_ip
}

output "public_instance_id" {
  value = module.ec2.public_instance_id
}

output "private_instance_id" {
  value = module.ec2.private_instance_id
}

output "public_instance_ip" {
  value = module.ec2.public_instance_ip
}

output "private_instance_ip" {
  value = module.ec2.private_instance_ip
}

output "public_security_group_id" {
  value = module.security_groups.public_security_group_id
}

output "private_security_group_id" {
  value = module.security_groups.private_security_group_id
}

output "routing_config" {
  value = module.route_tables.routing_config
}

output "security_config" {
  value = module.security_groups.security_config
}

output "compute_config" {
  value = module.ec2.compute_config
}

output "deployment" {
  description = "Resource IDs for real AWS verification after apply. No private key is stored here."
  value = {
    region                    = var.aws_region
    project_name              = var.project_name
    vpc_id                    = module.vpc.vpc_id
    public_subnet_id          = module.vpc.public_subnet_id
    private_subnet_id         = module.vpc.private_subnet_id
    internet_gateway_id       = module.vpc.internet_gateway_id
    default_security_group_id = module.vpc.default_security_group_id
    nat_gateway_id            = module.nat_gateway.nat_gateway_id
    nat_public_ip             = module.nat_gateway.public_ip
    public_route_table_id     = module.route_tables.public_route_table_id
    private_route_table_id    = module.route_tables.private_route_table_id
    public_security_group_id  = module.security_groups.public_security_group_id
    private_security_group_id = module.security_groups.private_security_group_id
    public_instance_id        = module.ec2.public_instance_id
    private_instance_id       = module.ec2.private_instance_id
    public_instance_ip        = module.ec2.public_instance_ip
    private_instance_ip       = module.ec2.private_instance_ip
    allowed_ssh_cidr          = var.allowed_ssh_cidr
    key_name                  = var.key_name
    ssh_user                  = "ubuntu"
  }
}
