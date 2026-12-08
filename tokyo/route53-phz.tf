#############################################################
# Private hosted zones for the hub endpoints
#
#   ssm.<region>.amazonaws.com          -> ssm endpoint IP
#   ssmmessages.<region>.amazonaws.com  -> ssmmessages endpoint IP
#   ec2messages.<region>.amazonaws.com  -> ec2messages endpoint IP
#   s3.<region>.amazonaws.com (+ *.s3)  -> s3 endpoint IP
#
# Each zone is associated with hub + spoke1 + spoke2, so instances
# in the spokes resolve AWS service names to the hub endpoint IPs.
# Singapore zones are ALSO associated with the Tokyo/Ireland spokes
# from ../cross-region-peering/spokes-dns-singapore-zones.tf
#############################################################

# Read the private IP of each endpoint's network interface
data "aws_network_interface" "hub_endpoint" {
  for_each = aws_vpc_endpoint.hub
  id       = tolist(each.value.network_interface_ids)[0]
}

resource "aws_route53_zone" "endpoint" {
  for_each = toset(local.endpoint_services)
  name     = "${each.value}.${var.region}.amazonaws.com"

  vpc {
    vpc_id = aws_vpc.hub_vpc.id
  }

  # Other VPCs are attached with aws_route53_zone_association (below,
  # and from ../cross-region-peering). Ignore them here, otherwise the
  # next apply in this folder would detach them.
  lifecycle {
    ignore_changes = [vpc]
  }

  tags = { Name = "${var.prefix}-${each.value}-phz" }
}

resource "aws_route53_zone_association" "spoke1" {
  for_each = aws_route53_zone.endpoint
  zone_id  = each.value.zone_id
  vpc_id   = aws_vpc.spoke1_vpc.id
}

resource "aws_route53_zone_association" "spoke2" {
  for_each = aws_route53_zone.endpoint
  zone_id  = each.value.zone_id
  vpc_id   = aws_vpc.spoke2_vpc.id
}

# Zone apex record: ssm.<region>.amazonaws.com, s3.<region>.amazonaws.com, ...
resource "aws_route53_record" "endpoint" {
  for_each = toset(local.endpoint_services)

  zone_id = aws_route53_zone.endpoint[each.value].zone_id
  name    = "${each.value}.${var.region}.amazonaws.com"
  type    = "A"
  ttl     = 60
  records = [data.aws_network_interface.hub_endpoint[each.value].private_ip]
}

# S3 virtual-hosted style: <bucket>.s3.<region>.amazonaws.com
resource "aws_route53_record" "s3_wildcard" {
  zone_id = aws_route53_zone.endpoint["s3"].zone_id
  name    = "*.s3.${var.region}.amazonaws.com"
  type    = "A"
  ttl     = 60
  records = [data.aws_network_interface.hub_endpoint["s3"].private_ip]
}
