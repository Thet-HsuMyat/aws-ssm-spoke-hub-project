#############################################################
# IAM Role for Session Manager
#############################################################

# IAM Role for EC2 instances to access Session Manager
resource "aws_iam_role" "singapore_session_manager_role" {
  name = "${var.singapore_spoke_vpc1_prefix}-session-manager-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name        = "${var.singapore_spoke_vpc1_prefix}-session-manager-role"
    environment = var.singapore_spoke_vpc1_environment
  }
}

# Attach AWS managed policy for Session Manager
resource "aws_iam_role_policy_attachment" "session_manager_policy" {
  role       = aws_iam_role.singapore_session_manager_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Instance profile for EC2 instances
resource "aws_iam_instance_profile" "singapore_session_manager_profile" {
  name = "${var.singapore_spoke_vpc1_prefix}-session-manager-profile"
  role = aws_iam_role.singapore_session_manager_role.name

  tags = {
    Name        = "${var.singapore_spoke_vpc1_prefix}-session-manager-profile"
    environment = var.singapore_spoke_vpc1_environment
  }
}

# #############################################################
# # Security Group for Session Manager
# #############################################################

# resource "aws_security_group" "session_manager_sg" {
#   name        = "${var.singapore_spoke_vpc1_prefix}-session-manager-sg"
#   description = "Security group for Session Manager access"
#   vpc_id      = aws_vpc.singapore_vpc.id

#   tags = {
#     Name        = "${var.singapore_spoke_vpc1_prefix}-session-manager-sg"
#     environment = var.singapore_spoke_vpc1_environment
#   }
# }

# # Egress rule for HTTPS traffic to VPC endpoints (Session Manager)
# resource "aws_vpc_security_group_egress_rule" "session_manager_https_egress" {
#   security_group_id = aws_security_group.session_manager_sg.id
#   # The recommended practice is least privilege: restrict outbound traffic to only the necessary destination IPs or endpoint security group for SSM connectivity.
#   referenced_security_group_id = aws_security_group.vpc_endpoint_sg.id
#   from_port                    = 443
#   to_port                      = 443
#   ip_protocol                  = "tcp"
#   description                  = "HTTPS outbound for Session Manager to VPC endpoints"

#   tags = {
#     Name        = "${var.singapore_prefix}-session-manager-https-egress"
#     environment = var.singapore_environment
#   }
# }

# # Egress rule for HTTPS traffic to S3 (for SSM Agent download via S3 Gateway Endpoint)
# resource "aws_vpc_security_group_egress_rule" "session_manager_s3_https_egress" {
#   security_group_id = aws_security_group.session_manager_sg.id
#   cidr_ipv4         = "0.0.0.0/0"
#   from_port         = 443
#   to_port           = 443
#   ip_protocol       = "tcp"
#   description       = "HTTPS outbound for S3 access via Gateway Endpoint"

#   tags = {
#     Name        = "${var.singapore_prefix}-session-manager-s3-https-egress"
#     environment = var.singapore_environment
#   }
# }

#############################################################
# VPC Endpoints for Session Manager
#############################################################

# VPC Endpoint for SSM
resource "aws_vpc_endpoint" "ssm" {
  vpc_id            = aws_vpc.hub_vpc.id
  service_name      = "com.amazonaws.${var.singapore_region}.ssm"
  vpc_endpoint_type = "Interface"
  subnet_ids = [
    aws_subnet.hub_private_subnet01.id
  ]
  security_group_ids  = [aws_security_group.hub_vpc_sg.id]
  private_dns_enabled = false # Spoke resolves via manually created PHZs (ssm, ssmmessages, ec2messages)

  tags = {
    Name        = "${var.hub_prefix}-ssm-endpoint"
    environment = var.hub_environment
  }
}

# VPC Endpoint for SSM Messages
resource "aws_vpc_endpoint" "ssm_messages" {
  vpc_id            = aws_vpc.hub_vpc.id
  service_name      = "com.amazonaws.${var.singapore_region}.ssmmessages"
  vpc_endpoint_type = "Interface"
  subnet_ids = [
    aws_subnet.hub_private_subnet01.id
  ]
  security_group_ids  = [aws_security_group.hub_vpc_sg.id]
  private_dns_enabled = false # Spoke resolves via manually created PHZs (ssm, ssmmessages, ec2messages)

  tags = {
    Name        = "${var.hub_prefix}-ssm-messages-endpoint"
    environment = var.hub_environment
  }
}

# VPC Endpoint for EC2 Messages
resource "aws_vpc_endpoint" "ec2_messages" {
  vpc_id            = aws_vpc.hub_vpc.id
  service_name      = "com.amazonaws.${var.singapore_region}.ec2messages"
  vpc_endpoint_type = "Interface"
  subnet_ids = [
    aws_subnet.hub_private_subnet01.id
  ]
  security_group_ids  = [aws_security_group.hub_vpc_sg.id]
  private_dns_enabled = false # Spoke resolves via manually created PHZs (ssm, ssmmessages, ec2messages)

  tags = {
    Name        = "${var.hub_prefix}-ec2-messages-endpoint"
    environment = var.hub_environment
  }
}



# # Security group for VPC Endpoints
# resource "aws_security_group" "vpc_endpoint_sg" {
#   name        = "${var.singapore_prefix}-vpc-endpoint-sg"
#   description = "Security group for VPC endpoints"
#   vpc_id      = aws_vpc.singapore_vpc.id

#   tags = {
#     Name        = "${var.singapore_prefix}-vpc-endpoint-sg"
#     environment = var.singapore_environment
#   }
# }

# # Ingress rule for HTTPS traffic from VPC
# resource "aws_vpc_security_group_ingress_rule" "vpc_endpoint_https_ingress" {
#   security_group_id = aws_security_group.vpc_endpoint_sg.id
#   cidr_ipv4         = var.singapore_vpc_address_space
#   from_port         = 443
#   to_port           = 443
#   ip_protocol       = "tcp"
#   description       = "HTTPS from VPC for Session Manager"

#   tags = {
#     Name        = "${var.singapore_prefix}-vpc-endpoint-https-ingress"
#     environment = var.singapore_environment
#   }
# }

# # Egress rule for all outbound traffic (VPC endpoints need this for AWS service communication)
# resource "aws_vpc_security_group_egress_rule" "vpc_endpoint_all_egress" {
#   security_group_id = aws_security_group.vpc_endpoint_sg.id
#   cidr_ipv4         = "0.0.0.0/0"
#   ip_protocol       = "-1"
#   description       = "All outbound traffic for VPC endpoint functionality"

#   tags = {
#     Name        = "${var.singapore_prefix}-vpc-endpoint-all-egress"
#     environment = var.singapore_environment
#   }
# }