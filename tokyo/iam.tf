#############################################################
# IAM role + instance profile for SSM
# IAM is GLOBAL: prefix (singapore/tokyo/ireland) keeps names unique
#############################################################
resource "aws_iam_role" "ssm_role" {
  name = "${var.prefix}-session-manager-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })

  tags = { Name = "${var.prefix}-session-manager-role" }
}

resource "aws_iam_role_policy_attachment" "ssm_core" {
  role       = aws_iam_role.ssm_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "ssm_profile" {
  name = "${var.prefix}-session-manager-profile"
  role = aws_iam_role.ssm_role.name

  tags = { Name = "${var.prefix}-session-manager-profile" }
}
