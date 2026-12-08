resource "aws_vpc_endpoint" "s3_interface" {
  vpc_id              = aws_vpc.hub_vpc.id
  service_name        = "com.amazonaws.ap-southeast-1.s3"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [aws_subnet.hub_private_subnet01.id]
  security_group_ids  = [aws_security_group.hub_vpc_sg.id] # inbound 443 from VPC
  private_dns_enabled = true

  dns_options {
    private_dns_only_for_inbound_resolver_endpoint = false # ⚠️ important, see below
  }

  tags = { Name = "${var.hub_prefix}-s3-interface-endpoint" }
}