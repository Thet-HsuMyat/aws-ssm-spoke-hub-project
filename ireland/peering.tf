#############################################################
# Same-region peering: Spoke1 <-> Hub, Spoke2 <-> Hub
# (Spoke1 <-> Spoke2 is NOT connected: peering is not transitive)
#############################################################
resource "aws_vpc_peering_connection" "spoke1_to_hub" {
  vpc_id      = aws_vpc.spoke1_vpc.id
  peer_vpc_id = aws_vpc.hub_vpc.id
  auto_accept = true

  tags = { Name = "${var.prefix}-spoke1-to-hub" }
}

resource "aws_route" "spoke1_to_hub" {
  route_table_id            = aws_route_table.spoke1_private_rtb01.id
  destination_cidr_block    = var.hub_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.spoke1_to_hub.id
}

resource "aws_route" "hub_to_spoke1" {
  route_table_id            = aws_route_table.hub_private_rtb01.id
  destination_cidr_block    = var.spoke1_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.spoke1_to_hub.id
}

resource "aws_vpc_peering_connection" "spoke2_to_hub" {
  vpc_id      = aws_vpc.spoke2_vpc.id
  peer_vpc_id = aws_vpc.hub_vpc.id
  auto_accept = true

  tags = { Name = "${var.prefix}-spoke2-to-hub" }
}

resource "aws_route" "spoke2_to_hub" {
  route_table_id            = aws_route_table.spoke2_private_rtb01.id
  destination_cidr_block    = var.hub_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.spoke2_to_hub.id
}

resource "aws_route" "hub_to_spoke2" {
  route_table_id            = aws_route_table.hub_private_rtb01.id
  destination_cidr_block    = var.spoke2_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.spoke2_to_hub.id
}
