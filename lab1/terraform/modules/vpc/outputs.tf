output "vpc_id" {
  value = aws_vpc.this.id
}

output "public_subnet_id" {
  value = aws_subnet.public.id
}

output "private_subnet_id" {
  value = aws_subnet.private.id
}

output "internet_gateway_id" {
  value = aws_internet_gateway.this.id
}

output "default_security_group_id" {
  value = aws_default_security_group.this.id
}

output "network_config" {
  value = {
    vpc_cidr                      = aws_vpc.this.cidr_block
    availability_zone             = aws_subnet.public.availability_zone
    public_subnet_cidr            = aws_subnet.public.cidr_block
    private_subnet_cidr           = aws_subnet.private.cidr_block
    public_auto_assign_public_ip  = aws_subnet.public.map_public_ip_on_launch
    private_auto_assign_public_ip = aws_subnet.private.map_public_ip_on_launch
    dns_support                   = aws_vpc.this.enable_dns_support
    dns_hostnames                 = aws_vpc.this.enable_dns_hostnames
    default_sg_ingress_count      = length(aws_default_security_group.this.ingress)
    default_sg_egress_count       = length(aws_default_security_group.this.egress)
  }
}
