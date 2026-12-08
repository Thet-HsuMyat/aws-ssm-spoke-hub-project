data "aws_availability_zones" "available" {
  state = "available"
  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}


#############################################################
# Singapore Spoke VPC-1
#############################################################
resource "aws_vpc" "singapore_spoke_vpc1" {

  cidr_block           = var.singapore_spoke_vpc1_address_space
  enable_dns_support   = true # default is true
  enable_dns_hostnames = true

  tags = {
    Name        = "${var.singapore_spoke_vpc1_prefix}-vpc"
    environment = "${var.singapore_spoke_vpc1_environment}"
  }
}

resource "aws_subnet" "singapore_private_subnet01" {
  vpc_id            = aws_vpc.singapore_spoke_vpc1.id
  cidr_block        = var.singapore_spoke_vpc1_private_subnet_cidr[0]
  availability_zone = data.aws_availability_zones.available.names[0]

  tags = {
    Name = "${var.singapore_spoke_vpc1_prefix}-private-subnet01-${var.singapore_region}"
  }
}


resource "aws_route_table" "singapore_private_rtb01" {
  vpc_id = aws_vpc.singapore_spoke_vpc1.id

  tags = {
    Name = "${var.singapore_spoke_vpc1_prefix}-private-rtb01"
  }
}


resource "aws_route_table_association" "singapore_private_subnet01_association" {
  subnet_id      = aws_subnet.singapore_private_subnet01.id
  route_table_id = aws_route_table.singapore_private_rtb01.id
}

#############################################################
# Singapore Spoke VPC-2
#############################################################
resource "aws_vpc" "singapore_spoke_vpc2" {

  cidr_block           = var.singapore_spoke_vpc2_address_space
  enable_dns_support   = true # default is true
  enable_dns_hostnames = true

  tags = {
    Name        = "${var.singapore_spoke_vpc2_prefix}-vpc"
    environment = "${var.singapore_spoke_vpc2_environment}"
  }
}

resource "aws_subnet" "singapore_private_subnet01" {
  vpc_id            = aws_vpc.singapore_spoke_vpc2.id
  cidr_block        = var.singapore_spoke_vpc2_private_subnet_cidr[0]
  availability_zone = data.aws_availability_zones.available.names[0]

  tags = {
    Name = "${var.singapore_spoke_vpc2_prefix}-private-subnet01-${var.singapore_region}"
  }
}


resource "aws_route_table" "singapore_private_rtb01" {
  vpc_id = aws_vpc.singapore_spoke_vpc2.id

  tags = {
    Name = "${var.singapore_spoke_vpc2_prefix}-private-rtb01"
  }
}


resource "aws_route_table_association" "singapore_private_subnet01_association" {
  subnet_id      = aws_subnet.singapore_private_subnet01.id
  route_table_id = aws_route_table.singapore_private_rtb01.id
}

#############################################################
# hub VPC 
#############################################################
resource "aws_vpc" "hub_vpc" {

  cidr_block           = var.hub_vpc_address_space
  enable_dns_support   = true # default is true
  enable_dns_hostnames = true

  tags = {
    Name        = "${var.hub_prefix}-vpc"
    environment = "${var.hub_environment}"
  }
}

resource "aws_subnet" "hub_private_subnet01" {
  vpc_id            = aws_vpc.hub_vpc.id
  cidr_block        = var.hub_private_subnet_cidr[0]
  availability_zone = data.aws_availability_zones.available.names[0]

  tags = {
    Name = "${var.hub_prefix}-private-subnet01-${var.hub_region}"
  }
}


resource "aws_route_table" "hub_private_rtb01" {
  vpc_id = aws_vpc.hub_vpc.id

  tags = {
    Name = "${var.hub_prefix}-private-rtb01"
  }
}


resource "aws_route_table_association" "hub_private_subnet01_association" {
  subnet_id      = aws_subnet.hub_private_subnet01.id
  route_table_id = aws_route_table.hub_private_rtb01.id
}
