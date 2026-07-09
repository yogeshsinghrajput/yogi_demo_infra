variable "project_name" { type = string }
variable "environment"  { type = string }
variable "subnet_ids"   { type = list(string) }
variable "security_group_ids" { type = list(string) }

resource "aws_efs_file_system" "monitoring" {
  creation_token = "${var.project_name}-${var.environment}-efs"
  encrypted      = true

  tags = {
    Name        = "${var.project_name}-${var.environment}-efs"
    Project     = var.project_name
    Environment = var.environment
  }
}

resource "aws_efs_mount_target" "monitoring" {
  count           = length(var.subnet_ids)
  file_system_id  = aws_efs_file_system.monitoring.id
  subnet_id       = var.subnet_ids[count.index]
  security_groups = var.security_group_ids
}

output "file_system_id" {
  value = aws_efs_file_system.monitoring.id
}

output "dns_name" {
  value = aws_efs_file_system.monitoring.dns_name
}
