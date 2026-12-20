provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = var.project
      Student   = var.student
      Env       = var.env
      ManagedBy = "terraform"
    }
  }
}

locals {
  name = "${var.student}-${var.env}"

  frontend_user_data = <<-EOT
    #!/bin/bash
    apt-get update -y
    apt-get install -y nginx rsync prometheus-node-exporter
    systemctl enable --now nginx prometheus-node-exporter
  EOT

  backend_user_data = <<-EOT
    #!/bin/bash
    apt-get update -y
    apt-get install -y rsync curl prometheus-node-exporter
    curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
    apt-get install -y nodejs
    systemctl enable --now prometheus-node-exporter
  EOT
}

module "vpc" {
  source = "../../modules/vpc"
  name   = local.name
}

module "sg" {
  source       = "../../modules/security-groups"
  name         = local.name
  vpc_id       = module.vpc.vpc_id
  devops_cidr  = var.devops_cidr
  backend_port = var.backend_port
  db_port      = var.db_port
}

module "frontend" {
  source             = "../../modules/ec2"
  name               = local.name
  role               = "frontend"
  instance_type      = var.app_instance_type
  subnet_id          = module.vpc.public_subnet_ids[0]
  security_group_ids = [module.sg.frontend_sg_id]
  key_name           = var.key_name
  user_data          = local.frontend_user_data
}

module "backend" {
  source             = "../../modules/ec2"
  name               = local.name
  role               = "backend"
  instance_type      = var.app_instance_type
  subnet_id          = module.vpc.public_subnet_ids[1]
  security_group_ids = [module.sg.backend_sg_id]
  key_name           = var.key_name
  user_data          = local.backend_user_data
}

module "rds" {
  source                = "../../modules/rds"
  name                  = "${local.name}-rds"
  engine                = var.db_engine
  vpc_security_group_id = module.sg.rds_sg_id
  subnet_ids            = module.vpc.private_subnet_ids
  db_name               = var.db_name
  username              = var.db_username
  password              = var.db_password
}
