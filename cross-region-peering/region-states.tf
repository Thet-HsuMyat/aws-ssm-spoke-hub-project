#############################################################
# Read hub VPC id / CIDR / route table from each region folder's
# state file. Apply singapore/, tokyo/, ireland/ FIRST.
#############################################################
data "terraform_remote_state" "singapore" {
  backend = "local"
  config  = { path = "${path.module}/../singapore/terraform.tfstate" }
}

data "terraform_remote_state" "tokyo" {
  backend = "local"
  config  = { path = "${path.module}/../tokyo/terraform.tfstate" }
}

data "terraform_remote_state" "ireland" {
  backend = "local"
  config  = { path = "${path.module}/../ireland/terraform.tfstate" }
}

locals {
  singapore = data.terraform_remote_state.singapore.outputs
  tokyo     = data.terraform_remote_state.tokyo.outputs
  ireland   = data.terraform_remote_state.ireland.outputs
}

#############################################################
# Remote spokes (Tokyo + Ireland) that get direct access to the
# Singapore hub endpoints. Keys: tokyo-spoke1, tokyo-spoke2, ...
#############################################################
locals {
  tokyo_spokes   = { for k, s in local.tokyo.spokes : "tokyo-${k}" => s }
  ireland_spokes = { for k, s in local.ireland.spokes : "ireland-${k}" => s }

  remote_spokes = merge(
    { for k, s in local.tokyo_spokes : k => merge(s, { region = local.tokyo.region }) },
    { for k, s in local.ireland_spokes : k => merge(s, { region = local.ireland.region }) },
  )
}
