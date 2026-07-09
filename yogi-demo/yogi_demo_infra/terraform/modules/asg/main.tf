variable "project_name" { type = string }
variable "environment"  { type = string }
variable "ami_id"        { type = string }
variable "instance_type" { type = string }
variable "key_name"      { type = string }
variable "subnet_ids"    { type = list(string) }
variable "security_group_ids" { type = list(string) }
variable "target_group_arns"  { type = list(string) }
variable "efs_dns_name"  { type = string }
variable "root_volume_size" { type = number; default = 30 }

resource "aws_launch_template" "monitoring" {
  name_prefix   = "${var.project_name}-${var.environment}-lt-"
  image_id      = var.ami_id
  instance_type = var.instance_type
  key_name      = var.key_name

  network_interfaces {
    associate_public_ip_address = false
    security_groups             = var.security_group_ids
  }

  block_device_mappings {
    device_name = "/dev/sda1"

    ebs {
      volume_size           = var.root_volume_size
      volume_type           = "gp3"
      delete_on_termination = true
      encrypted             = true
    }
  }

  # In the hybrid design:
  # - User Data handles infrastructure prep: mounting EFS and installing Python (which Ansible needs).
  # - Ansible handles configuration management: installing and configuring Prometheus, Grafana, Node Exporter.
  user_data = base64encode(<<-EOF
    #!/bin/bash
    set -e

    # Update packages and install python/nfs dependencies
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -y
    apt-get install -y nfs-common python3 python3-pip

    # 1. Mount EFS Shared Storage
    mkdir -p /shared
    echo "${var.efs_dns_name}:/ /shared nfs4 nfsvers=4.1,rsize=1048576,wsize=1048576,hard,timeo=600,retrans=2,noresvport,_netdev 0 0" >> /etc/fstab
    mount -a

    # Ensure directories exist with open permissions so Ansible roles can manage them
    mkdir -p /shared/grafana
    mkdir -p /shared/prometheus
    chmod 777 /shared/grafana
    chmod 777 /shared/prometheus
  EOF
  )

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name        = "${var.project_name}-${var.environment}-monitoring-instance"
      Project     = var.project_name
      Environment = var.environment
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_autoscaling_group" "monitoring" {
  name_prefix         = "${var.project_name}-${var.environment}-asg-"
  desired_capacity    = 2
  max_size            = 4
  min_size            = 2
  vpc_zone_identifier = var.subnet_ids
  target_group_arns   = var.target_group_arns

  launch_template {
    id      = aws_launch_template.monitoring.id
    version = "$Latest"
  }

  health_check_type         = "ELB"
  health_check_grace_period = 300

  force_delete = true

  tag {
    key                 = "Name"
    value               = "${var.project_name}-${var.environment}-monitoring-asg-instance"
    propagate_at_launch = true
  }

  lifecycle {
    create_before_destroy = true
  }
}

output "asg_name" {
  value = aws_autoscaling_group.monitoring.name
}
