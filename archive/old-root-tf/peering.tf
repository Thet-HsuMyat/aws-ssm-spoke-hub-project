#############################################################
# Peering Singapore  Spoke1 and Hub 
#############################################################
resource "aws_vpc_peering_connection" "singapore_vpc_peering_Hubvpc" {
  vpc_id      = aws_vpc.singapore_vpc.id
  peer_vpc_id = aws_vpc.hub_vpc.id
  auto_accept = true

  accepter {
    allow_remote_vpc_dns_resolution = true
  }

  requester {
    allow_remote_vpc_dns_resolution = true
  }

  #   tags = {
  #     Side = "Requester"
  #   }
}

resource "aws_route" "singapore_vpc_private_subnet01_to_hub_vpc_private_subnet01" {
  route_table_id            = aws_route_table.singapore_private_rtb01.id
  destination_cidr_block    = var.hub_vpc_address_space
  vpc_peering_connection_id = aws_vpc_peering_connection.singapore_vpc_peering_Hubvpc.id
}

resource "aws_route" "hub_vpc_private_subnet01_to_singapore_vpc_private_subnet01" {
  route_table_id            = aws_route_table.hub_private_rtb01.id
  destination_cidr_block    = var.singapore_spoke_vpc1_address_space
  vpc_peering_connection_id = aws_vpc_peering_connection.singapore_vpc_peering_Hubvpc.id
}