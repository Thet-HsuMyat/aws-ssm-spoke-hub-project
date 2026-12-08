#############################################################
# Security groups for remote spoke -> Singapore hub endpoints
# (security groups cannot reference SGs in another region, so CIDRs)
#############################################################

# Singapore hub endpoint SG: allow HTTPS in from Tokyo/Ireland spokes
resource "aws_vpc_security_group_ingress_rule" "singapore_hub_https_from_remote_spoke" {
  provider = aws.singapore
  for_each = local.remote_spokes

  security_group_id = local.singapore.hub_endpoints_sg_id
  cidr_ipv4         = each.value.vpc_cidr
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  description       = "HTTPS from ${each.key}"
}

# Tokyo spoke instance SGs: allow HTTPS out to the Singapore hub
resource "aws_vpc_security_group_egress_rule" "tokyo_spoke_https_to_singapore_hub" {
  provider = aws.tokyo
  for_each = local.tokyo_spokes

  security_group_id = each.value.sg_id
  cidr_ipv4         = local.singapore.hub_vpc_cidr
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  description       = "HTTPS to Singapore hub endpoints"
}

# Ireland spoke instance SGs: allow HTTPS out to the Singapore hub
resource "aws_vpc_security_group_egress_rule" "ireland_spoke_https_to_singapore_hub" {
  provider = aws.ireland
  for_each = local.ireland_spokes

  security_group_id = each.value.sg_id
  cidr_ipv4         = local.singapore.hub_vpc_cidr
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  description       = "HTTPS to Singapore hub endpoints"
}
