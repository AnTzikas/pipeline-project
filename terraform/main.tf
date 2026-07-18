module "network" {
  source = "./network"

  name_prefix = "cloud-platform"
  vpc_cidr    = "10.0.0.0/16"

  public_subnets = {
    "eu-north-1a" = "10.0.1.0/24"
    "eu-north-1b" = "10.0.2.0/24"
  }
}

locals {
  nodes = {
    "server"  = { az = "eu-north-1a", role = "server" }
    "agent-1" = { az = "eu-north-1b", role = "agent" }
    "agent-2" = { az = "eu-north-1a", role = "agent" }
  }
}

module "compute" {
  source = "./compute"

  name_prefix     = "cloud-platform"
  vpc_id          = module.network.vpc_id
  subnets_by_az   = module.network.public_subnet_by_az
  public_key_path = var.public_key_path

  instance_type = "c7i-flex.large"
  nodes         = local.nodes
}

module "storage" {
  source             = "./storage"
  name_prefix        = "cloud-platform"
  backup_bucket_name = "cloud-platform-pg-backups-957592002367"
}