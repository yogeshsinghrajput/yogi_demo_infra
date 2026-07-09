output "bastion_public_ip" {
  description = "Public IP of the Bastion Host"
  value       = module.bastion.public_ip
}

output "alb_dns_name" {
  description = "DNS Name of the Application Load Balancer"
  value       = module.alb.dns_name
}

output "efs_dns_name" {
  description = "DNS Name of the shared EFS filesystem"
  value       = module.efs.dns_name
}

output "grafana_url" {
  description = "URL to access Grafana"
  value       = "http://${module.alb.dns_name}"
}

output "prometheus_url" {
  description = "URL to access Prometheus"
  value       = "http://${module.alb.dns_name}:9090"
}

output "asg_name" {
  description = "Name of the Auto Scaling Group"
  value       = module.asg.asg_name
}
