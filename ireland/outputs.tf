#############################################################
# Outputs (also read by ../cross-region-peering)
#############################################################
output "region" {
  value = var.region
}

output "hub_vpc_id" {
  value = aws_vpc.hub_vpc.id
}

output "hub_vpc_cidr" {
  value = aws_vpc.hub_vpc.cidr_block
}

output "hub_route_table_id" {
  value = aws_route_table.hub_private_rtb01.id
}

output "vpc_endpoints" {
  value = { for k, v in aws_vpc_endpoint.hub : k => v.id }
}

output "private_hosted_zones" {
  value = { for k, v in aws_route53_zone.endpoint : k => v.zone_id }
}

output "instance_ids" {
  value = {
    spoke1 = aws_instance.spoke1_instance01.id
    spoke2 = aws_instance.spoke2_instance01.id
  }
}

output "session_manager_commands" {
  value = {
    spoke1 = "aws ssm start-session --region ${var.region} --target ${aws_instance.spoke1_instance01.id}"
    spoke2 = "aws ssm start-session --region ${var.region} --target ${aws_instance.spoke2_instance01.id}"
  }
}

#############################################################
# Used by ../cross-region-peering (spoke -> remote hub access)
#############################################################
output "hub_endpoints_sg_id" {
  value = aws_security_group.hub_endpoints_sg.id
}

output "spokes" {
  value = {
    spoke1 = {
      vpc_id         = aws_vpc.spoke1_vpc.id
      vpc_cidr       = aws_vpc.spoke1_vpc.cidr_block
      route_table_id = aws_route_table.spoke1_private_rtb01.id
      sg_id          = aws_security_group.spoke1_instance_sg.id
    }
    spoke2 = {
      vpc_id         = aws_vpc.spoke2_vpc.id
      vpc_cidr       = aws_vpc.spoke2_vpc.cidr_block
      route_table_id = aws_route_table.spoke2_private_rtb01.id
      sg_id          = aws_security_group.spoke2_instance_sg.id
    }
  }
}
