#############################################################
# Cross-region peering: Ireland Spoke1 / Spoke2 -> Singapore Hub
#
# Peering is NOT transitive: a Ireland spoke cannot reach Singapore
# through the Ireland hub. So each spoke gets its own peering to the
# Singapore hub, where the interface endpoints live.
#############################################################

# 1. Request (Ireland spoke side)
resource "aws_vpc_peering_connection" "ireland_spoke_to_singapore_hub" {
  provider = aws.ireland
  for_each = local.ireland_spokes

  vpc_id      = each.value.vpc_id
  peer_vpc_id = local.singapore.hub_vpc_id
  peer_region = local.singapore.region
  auto_accept = false

  tags = { Name = "${each.key}-to-singapore-hub" }
}

# 2. Accept (Singapore side)
resource "aws_vpc_peering_connection_accepter" "singapore_hub_accept_ireland_spoke" {
  provider = aws.singapore
  for_each = local.ireland_spokes

  vpc_peering_connection_id = aws_vpc_peering_connection.ireland_spoke_to_singapore_hub[each.key].id
  auto_accept               = true

  tags = { Name = "${each.key}-to-singapore-hub" }
}

# 3. Routes: Ireland spoke -> Singapore hub
resource "aws_route" "ireland_spoke_to_singapore_hub" {
  provider = aws.ireland
  for_each = local.ireland_spokes

  route_table_id            = each.value.route_table_id
  destination_cidr_block    = local.singapore.hub_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection_accepter.singapore_hub_accept_ireland_spoke[each.key].id
}

# 4. Routes: Singapore hub -> Ireland spoke (return traffic)
resource "aws_route" "singapore_hub_to_ireland_spoke" {
  provider = aws.singapore
  for_each = local.ireland_spokes

  route_table_id            = local.singapore.hub_route_table_id
  destination_cidr_block    = each.value.vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection_accepter.singapore_hub_accept_ireland_spoke[each.key].id
}
