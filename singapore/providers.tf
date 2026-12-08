provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project     = "pov-s25-ssm-hub-spoke"
      Region      = var.region
      environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}
