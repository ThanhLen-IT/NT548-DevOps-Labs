resource "aws_security_group" "public" {
  name_prefix = "${var.project_name}-public-"
  description = "SSH from the configured public IPv4 address"
  vpc_id      = var.vpc_id
  tags        = { Name = "${var.project_name}-public-sg" }
}

resource "aws_vpc_security_group_ingress_rule" "public_ssh" {
  security_group_id = aws_security_group.public.id
  description       = "SSH from the operator IPv4 /32"
  cidr_ipv4         = var.allowed_ssh_cidr
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
}

resource "aws_vpc_security_group_egress_rule" "public_outbound" {
  security_group_id = aws_security_group.public.id
  description       = "Outbound Internet and SSH to private EC2"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_security_group" "private" {
  name_prefix = "${var.project_name}-private-"
  description = "SSH only from instances assigned the public EC2 security group"
  vpc_id      = var.vpc_id
  tags        = { Name = "${var.project_name}-private-sg" }
}

resource "aws_vpc_security_group_ingress_rule" "private_ssh" {
  # checkov:skip=CKV_AWS_24:Bao dong gia - nguon la Public SG (referenced_security_group_id), khong co CIDR 0.0.0.0/0
  security_group_id            = aws_security_group.private.id
  description                  = "SSH from public EC2 security group"
  referenced_security_group_id = aws_security_group.public.id
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
}

resource "aws_vpc_security_group_egress_rule" "private_outbound" {
  security_group_id = aws_security_group.private.id
  description       = "Outbound traffic through the NAT Gateway"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_vpc_security_group_ingress_rule" "bad_ssh" {
  security_group_id = aws_security_group.public.id
  description       = "test only"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
}
