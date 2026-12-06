output "public_security_group_id" {
  value = aws_security_group.public.id
}

output "private_security_group_id" {
  value = aws_security_group.private.id
}

output "security_config" {
  value = {
    public_ssh_cidr       = aws_vpc_security_group_ingress_rule.public_ssh.cidr_ipv4
    public_ssh_from_port  = aws_vpc_security_group_ingress_rule.public_ssh.from_port
    public_ssh_to_port    = aws_vpc_security_group_ingress_rule.public_ssh.to_port
    private_ssh_source    = aws_vpc_security_group_ingress_rule.private_ssh.referenced_security_group_id
    private_ssh_cidr      = aws_vpc_security_group_ingress_rule.private_ssh.cidr_ipv4
    private_ssh_from_port = aws_vpc_security_group_ingress_rule.private_ssh.from_port
    private_ssh_to_port   = aws_vpc_security_group_ingress_rule.private_ssh.to_port
    public_group_id       = aws_security_group.public.id
    private_group_id      = aws_security_group.private.id
  }
}
