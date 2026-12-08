#############################################################
# HUB: endpoint security group - HTTPS in from both spokes
#############################################################
resource "aws_security_group" "hub_endpoints_sg" {
  name        = "${var.prefix}-hub-endpoints-sg"
  description = "Interface endpoints - HTTPS from spoke VPCs"
  vpc_id      = aws_vpc.hub_vpc.id
  tags        = { Name = "${var.prefix}-hub-endpoints-sg" }
}

resource "aws_vpc_security_group_ingress_rule" "hub_https_from_spoke1" {
  security_group_id = aws_security_group.hub_endpoints_sg.id
  cidr_ipv4         = var.spoke1_vpc_cidr
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  description       = "HTTPS from spoke1"
}

resource "aws_vpc_security_group_ingress_rule" "hub_https_from_spoke2" {
  security_group_id = aws_security_group.hub_endpoints_sg.id
  cidr_ipv4         = var.spoke2_vpc_cidr
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  description       = "HTTPS from spoke2"
}

#############################################################
# SPOKE security groups (one per VPC: an SG belongs to ONE VPC)
# Only HTTPS out to the hub endpoints.
#############################################################
resource "aws_security_group" "spoke1_instance_sg" {
  name        = "${var.prefix}-spoke1-instance-sg"
  description = "Spoke1 instance - HTTPS to hub endpoints"
  vpc_id      = aws_vpc.spoke1_vpc.id
  tags        = { Name = "${var.prefix}-spoke1-instance-sg" }
}

resource "aws_vpc_security_group_egress_rule" "spoke1_https_to_hub" {
  security_group_id = aws_security_group.spoke1_instance_sg.id
  cidr_ipv4         = var.hub_vpc_cidr
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  description       = "HTTPS to hub interface endpoints"
}

resource "aws_security_group" "spoke2_instance_sg" {
  name        = "${var.prefix}-spoke2-instance-sg"
  description = "Spoke2 instance - HTTPS to hub endpoints"
  vpc_id      = aws_vpc.spoke2_vpc.id
  tags        = { Name = "${var.prefix}-spoke2-instance-sg" }
}

resource "aws_vpc_security_group_egress_rule" "spoke2_https_to_hub" {
  security_group_id = aws_security_group.spoke2_instance_sg.id
  cidr_ipv4         = var.hub_vpc_cidr
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  description       = "HTTPS to hub interface endpoints"
}
