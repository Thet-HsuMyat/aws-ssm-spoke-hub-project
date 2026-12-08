
#############################################################
# Hub SECURITY GROUP
#############################################################

resource "aws_security_group" "hub_vpc_sg" {
  name        = "${var.hub_prefix}-vpc-sg"
  description = "hub service security group"
  vpc_id      = aws_vpc.hub_vpc.id

  tags = {
    Name = "${var.hub_prefix}-sg"
  }
}



# Ingress rule for HTTPS traffic to S3 (for SSM Agent download via S3 Interface Endpoint) From singapore
resource "aws_vpc_security_group_ingress_rule" "hub_vpc_s3_https_egress" {
  security_group_id = aws_security_group.hub_vpc_sg.id
  cidr_ipv4         = var.singapore_spoke_vpc1_address_space
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  description       = "HTTPS inbound for S3 access via Interface Endpoint"

  tags = {
    Name        = "${var.hub_prefix}-session-manager-s3-https-egress"
    environment = var.hub_environment
  }
}

# Egress rule for all outbound traffic (VPC endpoints need this for AWS service communication) HUB
resource "aws_vpc_security_group_egress_rule" "hub_vpc_endpoint_all_egress" {
  security_group_id = aws_security_group.hub_vpc_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
  description       = "All outbound traffic for VPC endpoint functionality"

  tags = {
    Name        = "${var.hub_prefix}-vpc-endpoint-all-egress"
    environment = var.hub_environment
  }
}


#############################################################
# singapore SECURITY GROUP
#############################################################

resource "aws_security_group" "singapore_session_manager_sg" {
  name        = "${var.singapore_spoke_vpc1_prefix}-sessionmanager-sg"
  description = "singapore service security group"
  vpc_id      = aws_vpc.singapore_vpc.id

  tags = {
    Name = "${var.singapore_spoke_vpc1_prefix}-sg"
  }
}



# Egress rule for HTTPS traffic to S3 (for SSM Agent download via S3 Interface Endpoint)
resource "aws_vpc_security_group_egress_rule" "session_manager_s3_https_egress" {
  security_group_id = aws_security_group.singapore_session_manager_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  description       = "HTTPS outbound for S3 access via Interface Endpoint"

  tags = {
    Name        = "${var.singapore_spoke_vpc1_prefix}-session-manager-s3-https-egress"
    environment = var.singapore_spoke_vpc1_environment
  }
}
