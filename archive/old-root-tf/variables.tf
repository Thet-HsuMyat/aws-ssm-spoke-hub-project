
#############################################################
# Singapore Spoke VPCs Variables
#############################################################
variable "singapore_region" {
  description = "The region where the resources are created."
  default     = "ap-southeast-1"
}

#############################################################
# Singapore Spoke VPC 1 Variables
#############################################################
variable "singapore_spoke_vpc1_address_space" {
  description = "The CIDR block for the singapore VPC."
  default     = "10.10.0.0/16"
}

variable "singapore_spoke_vpc1_prefix" {
  description = "The prefix for the singapore resources."
  default     = "singapore_spoke1"
}

variable "singapore_spoke_vpc1_environment" {
  description = "The environment for the singapore resources."
  default     = "spoke1_dev"
}

# variable "singapore_public_subnet_cidr" {
#   description = "The CIDR block for the singapore public subnets."
#   default     = ["10.0.1.0/24"]
# }

variable "singapore_private_subnet_cidr" {
  description = "The CIDR block for the singapore private subnets."
  default     = ["10.10.251.0/24"]
}

variable "aws_instance_type" {
  description = "Specifies the AWS instance type."
  default     = "t3.micro"
}

#############################################################
# Singapore Spoke VPC 2 Variables
#############################################################
variable "singapore_spoke_vpc2_address_space" {
  description = "The CIDR block for the singapore VPC."
  default     = "10.20.0.0/16"
}

variable "singapore_spoke_vpc2_prefix" {
  description = "The prefix for the singapore resources."
  default     = "singapore_spoke2"
}

variable "singapore_spoke_vpc2_environment" {
  description = "The environment for the singapore resources."
  default     = "spoke2_dev"
}

# variable "singapore_public_subnet_cidr" {
#   description = "The CIDR block for the singapore public subnets."
#   default     = ["10.0.1.0/24"]
# }

variable "singapore_spoke_vpc2 _private_subnet_cidr" {
  description = "The CIDR block for the singapore private subnets."
  default     = ["10.20.251.0/24"]
}

variable "aws_instance_type" {
  description = "Specifies the AWS instance type."
  default     = "t3.micro"
}


#############################################################
# hub VPC Variables
#############################################################
variable "hub_region" {
  description = "The region where the resources are created."
  default     = "ap-southeast-1"
}

variable "hub_vpc_address_space" {
  description = "The CIDR block for the hub VPC."
  default     = "10.0.0.0/16"
}

variable "hub_prefix" {
  description = "The prefix for the hub resources."
  default     = "hub"
}

variable "hub_environment" {
  description = "The environment for the hub resources."
  default     = "dev"
}

variable "hub_private_subnet_cidr" {
  description = "The CIDR block for the hub private subnets."
  default     = ["10.0.2.0/24"]
}

# variable "hub_s3_endpoint_dns" {
#   type    = string
#   default = "vpce-031e7b5eb5c13527d-grvdk0z2.s3.ap-southeast-1.vpce.amazonaws.com"
# }
