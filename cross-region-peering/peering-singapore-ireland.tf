#############################################################
# Cross-region peering: Singapore Hub <-> Ireland Hub
#
# Cross-region peering cannot use auto_accept: the request is
# created in Singapore and accepted in Ireland with a separate resource.
#############################################################

# 1. Request (Singapore side)
resource "aws_vpc_peering_connection" "singapore_hub_to_ireland_hub" {
  provider = aws.singapore

  vpc_id      = local.singapore.hub_vpc_id
  peer_vpc_id = local.ireland.hub_vpc_id
  peer_region = local.ireland.region
  auto_accept = false

  tags = { Name = "singapore-hub-to-ireland-hub" }
}

# 2. Accept (Ireland side)
resource "aws_vpc_peering_connection_accepter" "ireland_hub_accept_singapore_hub" {
  provider = aws.ireland

  vpc_peering_connection_id = aws_vpc_peering_connection.singapore_hub_to_ireland_hub.id
  auto_accept               = true

  tags = { Name = "singapore-hub-to-ireland-hub" }
}

# 3. DNS option on each side (set after the peering is active)
resource "aws_vpc_peering_connection_options" "singapore_side_ireland" {
  provider                  = aws.singapore
  vpc_peering_connection_id = aws_vpc_peering_connection_accepter.ireland_hub_accept_singapore_hub.id

  requester {
    allow_remote_vpc_dns_resolution = true
  }
}

resource "aws_vpc_peering_connection_options" "ireland_side_singapore" {
  provider                  = aws.ireland
  vpc_peering_connection_id = aws_vpc_peering_connection_accepter.ireland_hub_accept_singapore_hub.id

  accepter {
    allow_remote_vpc_dns_resolution = true
  }
}

# 4. Routes in both hub route tables
resource "aws_route" "singapore_hub_to_ireland_hub" {
  provider = aws.singapore

  route_table_id            = local.singapore.hub_route_table_id
  destination_cidr_block    = local.ireland.hub_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection_accepter.ireland_hub_accept_singapore_hub.id
}

resource "aws_route" "ireland_hub_to_singapore_hub" {
  provider = aws.ireland

  route_table_id            = local.ireland.hub_route_table_id
  destination_cidr_block    = local.singapore.hub_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection_accepter.ireland_hub_accept_singapore_hub.id
}
