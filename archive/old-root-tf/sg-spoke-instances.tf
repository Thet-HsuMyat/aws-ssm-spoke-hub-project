
#############################################################
# singapore PRIVATE INSTANCE 01
# Packer Ubuntu AMI - SSM Agent removed
# Customer Service : Port 9001
# Upstream         : Account EC2 Port 9002
#############################################################

data "aws_ami" "singapore_spoke_instance_ami" {
  owners = ["self"] # AMIs owned by the account running Terraform

  filter {
    name   = "image-id"
    values = ["ami-02b19faa781ad6638"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}


resource "aws_instance" "singapore_spoke_instance_01" {

  ami           = data.aws_ami.singapore_spoke_instance_ami.id
  instance_type = var.aws_instance_type
  subnet_id     = aws_subnet.singapore_private_subnet01.id

  iam_instance_profile = aws_iam_instance_profile.singapore_session_manager_profile.name
  vpc_security_group_ids = [
    aws_security_group.singapore_session_manager_sg.id
  ]

  user_data_replace_on_change = true

  user_data = <<-EOF
#!/bin/bash
set -euxo pipefail

exec > /var/log/user-data.log 2>&1

#############################################################
# 1. INSTALL SSM AGENT FROM S3
#############################################################

echo "Installing SSM Agent..."

wget -O /tmp/amazon-ssm-agent.deb \
  https://s3.${var.singapore_region}.amazonaws.com/amazon-ssm-${var.singapore_region}/latest/debian_amd64/amazon-ssm-agent.deb

dpkg -i /tmp/amazon-ssm-agent.deb

systemctl enable --now amazon-ssm-agent

echo "SSM Agent installation completed."

EOF

  depends_on = [
    aws_iam_role_policy_attachment.session_manager_policy,
    aws_vpc_endpoint.s3_interface,
    aws_route53_record.singapore_s3_apex,
    aws_route53_record.singapore_s3_wildcard,
    aws_vpc_peering_connection.singapore_vpc_peering_Hubvpc,
    aws_route.singapore_vpc_private_subnet01_to_hub_vpc_private_subnet01,
    aws_route.hub_vpc_private_subnet01_to_singapore_vpc_private_subnet01,
    aws_vpc_security_group_ingress_rule.hub_vpc_s3_https_egress
  ]

  tags = {
    Name        = "${var.singapore_spoke_vpc1_prefix}-private-instance01"
    environment = var.singapore_spoke_vpc1_environment
    Service     = "singapore"
  }
}

resource "aws_instance" "singapore_spoke_instance_02" {

  ami           = data.aws_ami.singapore_spoke_instance_ami.id
  instance_type = var.aws_instance_type
  subnet_id     = aws_subnet.singapore_private_subnet02.id

  iam_instance_profile = aws_iam_instance_profile.singapore_session_manager_profile.name
  vpc_security_group_ids = [
    aws_security_group.singapore_session_manager_sg.id
  ]

  user_data_replace_on_change = true

  user_data = <<-EOF
#!/bin/bash
set -euxo pipefail

exec > /var/log/user-data.log 2>&1

#############################################################
# 1. INSTALL SSM AGENT FROM S3
#############################################################

echo "Installing SSM Agent..."

wget -O /tmp/amazon-ssm-agent.deb \
  https://s3.${var.singapore_region}.amazonaws.com/amazon-ssm-${var.singapore_region}/latest/debian_amd64/amazon-ssm-agent.deb

dpkg -i /tmp/amazon-ssm-agent.deb

systemctl enable --now amazon-ssm-agent

echo "SSM Agent installation completed."

EOF

  depends_on = [
    aws_iam_role_policy_attachment.session_manager_policy,
    aws_vpc_endpoint.s3_interface,
    aws_route53_record.singapore_s3_apex,
    aws_route53_record.singapore_s3_wildcard,
    aws_vpc_peering_connection.singapore_vpc_peering_Hubvpc,
    aws_route.singapore_vpc_private_subnet01_to_hub_vpc_private_subnet01,
    aws_route.hub_vpc_private_subnet01_to_singapore_vpc_private_subnet01,
    aws_vpc_security_group_ingress_rule.hub_vpc_s3_https_egress
  ]

  tags = {
    Name        = "${var.singapore_spoke_vpc2_prefix}-private-instance02"
    environment = var.singapore_spoke_vpc2_environment
    Service     = "singapore"
  }
}
