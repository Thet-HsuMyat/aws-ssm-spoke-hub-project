#############################################################
# One provider per region. Cross-region peering needs both
# sides: the requester (Singapore) and the accepter (Tokyo/Ireland).
#############################################################
provider "aws" {
  alias  = "singapore"
  region = "ap-southeast-1"
  default_tags {
    tags = { Project = "pov-s25-ssm-hub-spoke", ManagedBy = "terraform" }
  }
}

provider "aws" {
  alias  = "tokyo"
  region = "ap-northeast-1"
  default_tags {
    tags = { Project = "pov-s25-ssm-hub-spoke", ManagedBy = "terraform" }
  }
}

provider "aws" {
  alias  = "ireland"
  region = "eu-west-1"
  default_tags {
    tags = { Project = "pov-s25-ssm-hub-spoke", ManagedBy = "terraform" }
  }
}
