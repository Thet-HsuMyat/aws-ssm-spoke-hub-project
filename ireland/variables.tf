#############################################################
# Ireland settings - the ONLY file that differs between
# singapore/, tokyo/ and ireland/
#
# CIDR plan (no overlap anywhere, needed for cross-region peering):
#   10.<0|1|2>.0.0/16   = hub      (singapore|tokyo|ireland)
#   10.1<0|1|2>.0.0/16  = spoke1
#   10.2<0|1|2>.0.0/16  = spoke2
#############################################################
variable "region" {
  description = "AWS region for this folder"
  default     = "eu-west-1"
}

variable "prefix" {
  description = "Name prefix for all resources (also keeps global IAM names unique)"
  default     = "ireland"
}

variable "environment" {
  default = "dev"
}

#--------------------------- Hub ---------------------------
variable "hub_vpc_cidr" {
  default = "10.2.0.0/16"
}

variable "hub_private_subnet_cidr" {
  default = "10.2.2.0/24"
}

#------------------------- Spoke 1 -------------------------
variable "spoke1_vpc_cidr" {
  default = "10.12.0.0/16"
}

variable "spoke1_private_subnet_cidr" {
  default = "10.12.251.0/24"
}

#------------------------- Spoke 2 -------------------------
variable "spoke2_vpc_cidr" {
  default = "10.22.0.0/16"
}

variable "spoke2_private_subnet_cidr" {
  default = "10.22.251.0/24"
}

#------------------------ Instances ------------------------
variable "ami_id" {
  description = "Packer AMI lab-ireland-fakeservice (AMIs are regional)"
  default     = "ami-01c76717ea57fa939"
}

variable "instance_type" {
  default = "t3.micro"
}

#------------------------- S3 / agent -------------------------
variable "enable_s3_endpoint" {
  description = "Create the S3 interface endpoint + S3 private hosted zone in this hub. Only Singapore has one; Tokyo/Ireland use it over cross-region peering."
  default     = false
}

variable "agent_download_region" {
  description = "Region whose S3 bucket (amazon-ssm-<region>) user_data downloads the SSM agent from"
  default     = "ap-southeast-1"
}
