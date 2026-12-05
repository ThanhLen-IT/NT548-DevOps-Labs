resource "aws_eip" "this" {
  domain = "vpc"
  tags   = { Name = "${var.project_name}-nat-eip" }
}

resource "aws_nat_gateway" "this" {
  allocation_id     = aws_eip.this.id
  subnet_id         = var.public_subnet_id
  connectivity_type = "public"
  tags              = { Name = "${var.project_name}-nat" }
}
