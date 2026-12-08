#############################################################
# SPOKE VPC 1 (no IGW / NAT / endpoints)
#############################################################
resource "aws_vpc" "spoke1_vpc" {
  cidr_block           = var.spoke1_vpc_cidr
  enable_dns_support   = true # required for private hosted zones
  enable_dns_hostnames = true

  tags = { Name = "${var.prefix}-spoke1-vpc" }
}

resource "aws_subnet" "spoke1_private_subnet01" {
  vpc_id            = aws_vpc.spoke1_vpc.id
  cidr_block        = var.spoke1_private_subnet_cidr
  availability_zone = data.aws_availability_zones.available.names[0]

  tags = { Name = "${var.prefix}-spoke1-private-subnet01" }
}

resource "aws_route_table" "spoke1_private_rtb01" {
  vpc_id = aws_vpc.spoke1_vpc.id
  tags   = { Name = "${var.prefix}-spoke1-private-rtb01" }
}

resource "aws_route_table_association" "spoke1_private_subnet01" {
  subnet_id      = aws_subnet.spoke1_private_subnet01.id
  route_table_id = aws_route_table.spoke1_private_rtb01.id
}

#############################################################
# SPOKE VPC 2 (no IGW / NAT / endpoints)
#############################################################
resource "aws_vpc" "spoke2_vpc" {
  cidr_block           = var.spoke2_vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "${var.prefix}-spoke2-vpc" }
}

resource "aws_subnet" "spoke2_private_subnet01" {
  vpc_id            = aws_vpc.spoke2_vpc.id
  cidr_block        = var.spoke2_private_subnet_cidr
  availability_zone = data.aws_availability_zones.available.names[0]

  tags = { Name = "${var.prefix}-spoke2-private-subnet01" }
}

resource "aws_route_table" "spoke2_private_rtb01" {
  vpc_id = aws_vpc.spoke2_vpc.id
  tags   = { Name = "${var.prefix}-spoke2-private-rtb01" }
}

resource "aws_route_table_association" "spoke2_private_subnet01" {
  subnet_id      = aws_subnet.spoke2_private_subnet01.id
  route_table_id = aws_route_table.spoke2_private_rtb01.id
}
