resource "aws_route_table" "route_table" {
  vpc_id = var.vpc_id

  tags = {
    Name = "${var.vpc_name}-route-table"
  }
}

resource "aws_route" "route" {
  route_table_id         = aws_route_table.route_table.id
  destination_cidr_block = var.destination_cidr_block
  gateway_id             = var.gateway_id

  depends_on = [aws_route_table.route_table]
}

resource "aws_route_table_association" "association" {
  subnet_id      = var.subnet_id
  route_table_id = aws_route_table.route_table.id
}
