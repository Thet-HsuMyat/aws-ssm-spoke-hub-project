#############################################################
# Interface endpoints in the HUB (ssm, ssmmessages, ec2messages)
# + s3 only where var.enable_s3_endpoint = true (Singapore). Tokyo and
# Ireland spokes download the agent through the Singapore S3 endpoint.
#
# private_dns_enabled = false : AWS-managed private DNS only works
# inside the hub VPC. We create our own private hosted zones in
# route53-phz.tf and attach them to the hub AND both spokes.
#############################################################
locals {
  endpoint_services = concat(
    ["ssm", "ssmmessages", "ec2messages"],
    var.enable_s3_endpoint ? ["s3"] : []
  )
}

resource "aws_vpc_endpoint" "hub" {
  for_each = toset(local.endpoint_services)

  vpc_id              = aws_vpc.hub_vpc.id
  service_name        = "com.amazonaws.${var.region}.${each.value}"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [aws_subnet.hub_private_subnet01.id]
  security_group_ids  = [aws_security_group.hub_endpoints_sg.id]
  private_dns_enabled = false

  tags = { Name = "${var.prefix}-hub-${each.value}-endpoint" }
}
