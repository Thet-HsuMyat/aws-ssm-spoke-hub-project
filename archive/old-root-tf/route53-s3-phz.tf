#############################################################
# Private Hosted Zone for S3 (Spoke / Singapore VPC)
#
# The S3 Interface Endpoint lives in the Hub VPC. Its "private DNS"
# only works inside the Hub VPC; VPC peering does NOT share it.
# Without this zone, s3.ap-southeast-1.amazonaws.com resolves to
# public IPs in the Spoke VPC, wget in user_data fails, and the
# SSM Agent is never installed.
#############################################################

data "aws_network_interface" "s3_interface_endpoint_eni" {
  id = tolist(aws_vpc_endpoint.s3_interface.network_interface_ids)[0]
}

resource "aws_route53_zone" "singapore_s3_phz" {
  name = "s3.${var.singapore_region}.amazonaws.com"

  vpc {
    vpc_id = aws_vpc.singapore_vpc.id
  }

  tags = {
    Name        = "${var.singapore_spoke_vpc1_prefix}-s3-phz"
    environment = var.singapore_spoke_vpc1_environment
  }
}

# Path-style: https://s3.ap-southeast-1.amazonaws.com/<bucket>/<key>  (used by user_data)
resource "aws_route53_record" "singapore_s3_apex" {
  zone_id = aws_route53_zone.singapore_s3_phz.zone_id
  name    = "s3.${var.singapore_region}.amazonaws.com"
  type    = "A"
  ttl     = 60
  records = [data.aws_network_interface.s3_interface_endpoint_eni.private_ip]
}

# Virtual-hosted style: https://<bucket>.s3.ap-southeast-1.amazonaws.com/<key>
resource "aws_route53_record" "singapore_s3_wildcard" {
  zone_id = aws_route53_zone.singapore_s3_phz.zone_id
  name    = "*.s3.${var.singapore_region}.amazonaws.com"
  type    = "A"
  ttl     = 60
  records = [data.aws_network_interface.s3_interface_endpoint_eni.private_ip]
}
