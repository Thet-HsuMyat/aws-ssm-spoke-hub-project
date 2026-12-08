#############################################################
# Cross-region peering: Singapore Hub <-> Tokyo Hub
#
# Cross-region peering cannot use auto_accept: the request is
# created in Singapore and accepted in Tokyo with a separate resource.
#############################################################

# 1. Request (Singapore side)
resource "aws_vpc_peering_connection" "singapore_hub_to_tokyo_hub" {
  provider = aws.singapore

  vpc_id      = local.singapore.hub_vpc_id
  peer_vpc_id = local.tokyo.hub_vpc_id
  peer_region = local.tokyo.region
  auto_accept = false

  tags = { Name = "singapore-hub-to-tokyo-hub" }
}

# 2. Accept (Tokyo side)
resource "aws_vpc_peering_connection_accepter" "tokyo_hub_accept_singapore_hub" {
  provider = aws.tokyo

  vpc_peering_connection_id = aws_vpc_peering_connection.singapore_hub_to_tokyo_hub.id
  auto_accept               = true

  tags = { Name = "singapore-hub-to-tokyo-hub" }
}

# 3. DNS option on each side (set after the peering is active)
resource "aws_vpc_peering_connection_options" "singapore_side_tokyo" {
  provider                  = aws.singapore
  vpc_peering_connection_id = aws_vpc_peering_connection_accepter.tokyo_hub_accept_singapore_hub.id

  requester {
    allow_remote_vpc_dns_resolution = true
  }
}

resource "aws_vpc_peering_connection_options" "tokyo_side_singapore" {
  provider                  = aws.tokyo
  vpc_peering_connection_id = aws_vpc_peering_connection_accepter.tokyo_hub_accept_singapore_hub.id

  accepter {
    allow_remote_vpc_dns_resolution = true
  }
}

# 4. Routes in both hub route tables
resource "aws_route" "singapore_hub_to_tokyo_hub" {
  provider = aws.singapore

  route_table_id            = local.singapore.hub_route_table_id
  destination_cidr_block    = local.tokyo.hub_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection_accepter.tokyo_hub_accept_singapore_hub.id
}

resource "aws_route" "tokyo_hub_to_singapore_hub" {
  provider = aws.tokyo

  route_table_id            = local.tokyo.hub_route_table_id
  destination_cidr_block    = local.singapore.hub_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection_accepter.tokyo_hub_accept_singapore_hub.id
}
