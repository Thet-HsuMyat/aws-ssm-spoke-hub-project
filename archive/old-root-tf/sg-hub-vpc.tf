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
