# ─────────────────────────────────────────────────────────────────────────────
# AWS HA Observability & Monitoring Infrastructure Configuration
# ─────────────────────────────────────────────────────────────────────────────

aws_region         = "us-east-1"
project_name       = "yogi-demo"
environment        = "prod"

vpc_cidr           = "10.0.0.0/16"
public_subnet_cidrs = ["10.0.1.0/24", "10.0.2.0/24"]
private_subnet_cidrs = ["10.0.11.0/24", "10.0.12.0/24"]
availability_zones  = ["us-east-1a", "us-east-1b"]

# ⚠️ Restrict to your home/office IP in production (e.g. "98.12.34.56/32")
allowed_cidr       = "0.0.0.0/0"

instance_type      = "t3.medium"
ami_id             = "ami-0c7217cdde317cfec" # Ubuntu 22.04 LTS (us-east-1)

# Name of your EC2 key pair (must exist in AWS Console prior to deployment)
key_name           = "your-key-pair-name"

root_volume_size   = 30
