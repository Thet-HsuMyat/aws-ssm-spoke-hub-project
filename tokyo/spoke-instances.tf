#############################################################
# Spoke instances (Packer fake-service AMI, SSM Agent removed)
# user_data installs the SSM Agent from S3 via the hub endpoint.
#############################################################
locals {
  # Every region downloads the agent from the Singapore bucket through the
  # Singapore hub S3 endpoint (the .deb is the same in every region).
  user_data = templatefile("${path.module}/../shared/install-ssm-agent.sh.tftpl", {
    s3_region = var.agent_download_region
  })

}

resource "aws_instance" "spoke1_instance01" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.spoke1_private_subnet01.id
  iam_instance_profile   = aws_iam_instance_profile.ssm_profile.name
  vpc_security_group_ids = [aws_security_group.spoke1_instance_sg.id]

  user_data                   = local.user_data
  user_data_replace_on_change = true

  depends_on = [
    aws_iam_role_policy_attachment.ssm_core,
    aws_route.spoke1_to_hub,
    aws_route.hub_to_spoke1,
    aws_route53_zone_association.spoke1,
    aws_route53_record.endpoint,
    aws_vpc_security_group_ingress_rule.hub_https_from_spoke1,
  ]

  tags = {
    Name    = "${var.prefix}-spoke1-instance01"
    Service = var.prefix
  }
}

resource "aws_instance" "spoke2_instance01" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.spoke2_private_subnet01.id
  iam_instance_profile   = aws_iam_instance_profile.ssm_profile.name
  vpc_security_group_ids = [aws_security_group.spoke2_instance_sg.id]

  user_data                   = local.user_data
  user_data_replace_on_change = true

  depends_on = [
    aws_iam_role_policy_attachment.ssm_core,
    aws_route.spoke2_to_hub,
    aws_route.hub_to_spoke2,
    aws_route53_zone_association.spoke2,
    aws_route53_record.endpoint,
    aws_vpc_security_group_ingress_rule.hub_https_from_spoke2,
  ]

  tags = {
    Name    = "${var.prefix}-spoke2-instance01"
    Service = var.prefix
  }
}
