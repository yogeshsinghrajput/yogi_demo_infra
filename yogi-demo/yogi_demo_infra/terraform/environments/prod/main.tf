terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket         = "my-terraform-state-bucket"
    key            = "prod/monitoring/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-state-lock"
    encrypt        = true
  }
}

provider "aws" {
  region = var.aws_region
}

# ── VPC ─────────────────────────────────────────────────────────────────────
module "vpc" {
  source = "../../modules/vpc"

  project_name        = var.project_name
  environment         = var.environment
  vpc_cidr            = var.vpc_cidr
  public_subnet_cidrs = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  availability_zones  = var.availability_zones
}

# ── Security Groups ──────────────────────────────────────────────────────────
module "security_groups" {
  source = "../../modules/security-groups"

  project_name = var.project_name
  environment  = var.environment
  vpc_id       = module.vpc.vpc_id
  vpc_cidr     = var.vpc_cidr
  allowed_cidr = var.allowed_cidr
}

# ── Bastion Host ─────────────────────────────────────────────────────────────
module "bastion" {
  source = "../../modules/bastion"

  project_name       = var.project_name
  environment        = var.environment
  ami_id             = var.ami_id
  instance_type      = "t3.micro"
  key_name           = var.key_name
  subnet_id          = module.vpc.public_subnet_ids[0] # Place in first public subnet
  security_group_ids = [module.security_groups.bastion_sg_id]
}

# ── Shared Persistent Storage (EFS) ──────────────────────────────────────────
module "efs" {
  source = "../../modules/efs"

  project_name       = var.project_name
  environment        = var.environment
  subnet_ids         = module.vpc.private_subnet_ids
  security_group_ids = [module.security_groups.efs_sg_id]
}

# ── Application Load Balancer ─────────────────────────────────────────────────
module "alb" {
  source = "../../modules/alb"

  project_name       = var.project_name
  environment        = var.environment
  vpc_id             = module.vpc.vpc_id
  subnet_ids         = module.vpc.public_subnet_ids
  security_group_ids = [module.security_groups.alb_sg_id]
}

# ── Auto Scaling Group (Prometheus + Grafana Private Instances) ───────────────
module "asg" {
  source = "../../modules/asg"

  project_name       = var.project_name
  environment        = var.environment
  ami_id             = var.ami_id
  instance_type      = var.instance_type
  key_name           = var.key_name
  subnet_ids         = module.vpc.private_subnet_ids
  security_group_ids = [module.security_groups.monitoring_sg_id]
  target_group_arns  = [
    module.alb.grafana_tg_arn,
    module.alb.prometheus_tg_arn
  ]
  efs_dns_name       = module.efs.dns_name
  root_volume_size   = var.root_volume_size
}
