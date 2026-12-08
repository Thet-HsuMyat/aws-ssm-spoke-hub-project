#############################################################
# DNS: attach Singapore's private hosted zones to Tokyo/Ireland spokes
#
#   ssm.ap-southeast-1.amazonaws.com         -> Singapore hub endpoint IP
#   ssmmessages / ec2messages / s3 (+ *.s3)  -> Singapore hub endpoint IPs
#
# A hosted zone is global, so it can be associated with a VPC in any
# region (vpc_region). The spokes keep their own region's zones too
# (ssm.ap-northeast-1..., ssm.eu-west-1...), so local SSM keeps working.
#############################################################
locals {
  singapore_zone_associations = {
    for pair in setproduct(keys(local.remote_spokes), keys(local.singapore.private_hosted_zones)) :
    "${pair[0]}-${pair[1]}" => {
      spoke   = pair[0]
      zone_id = local.singapore.private_hosted_zones[pair[1]]
    }
  }
}

resource "aws_route53_zone_association" "singapore_zone_to_remote_spoke" {
  provider = aws.singapore
  for_each = local.singapore_zone_associations

  zone_id    = each.value.zone_id
  vpc_id     = local.remote_spokes[each.value.spoke].vpc_id
  vpc_region = local.remote_spokes[each.value.spoke].region
}
