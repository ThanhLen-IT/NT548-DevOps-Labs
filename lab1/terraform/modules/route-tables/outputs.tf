output "public_route_table_id" {
  value = aws_route_table.public.id
}

output "private_route_table_id" {
  value = aws_route_table.private.id
}

output "routing_config" {
  value = {
    public_destination  = aws_route.public_internet.destination_cidr_block
    private_destination = aws_route.private_internet.destination_cidr_block
    public_gateway_id   = aws_route.public_internet.gateway_id
    private_nat_id      = aws_route.private_internet.nat_gateway_id
    public_subnet_id    = aws_route_table_association.public.subnet_id
    private_subnet_id   = aws_route_table_association.private.subnet_id
  }
}
