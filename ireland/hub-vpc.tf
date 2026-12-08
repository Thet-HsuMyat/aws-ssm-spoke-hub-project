data "aws_availability_zones" "available" {
  state = "available"
  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

#############################################################
# HUB VPC - holds the interface endpoints (no IGW / NAT)
#############################################################
resource "aws_vpc" "hub_vpc" {
  cidr_block           = var.hub_vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "${var.prefix}-hub-vpc" }
}

resource "aws_subnet" "hub_private_subnet01" {
  vpc_id            = aws_vpc.hub_vpc.id
  cidr_block        = var.hub_private_subnet_cidr
  availability_zone = data.aws_availability_zones.available.names[0]

  tags = { Name = "${var.prefix}-hub-private-subnet01" }
}

resource "aws_route_table" "hub_private_rtb01" {
  vpc_id = aws_vpc.hub_vpc.id
  tags   = { Name = "${var.prefix}-hub-private-rtb01" }
}

resource "aws_route_table_association" "hub_private_subnet01" {
  subnet_id      = aws_subnet.hub_private_subnet01.id
  route_table_id = aws_route_table.hub_private_rtb01.id
}
