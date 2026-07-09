variable "project_name" { type = string }
variable "environment"  { type = string }
variable "vpc_id"        { type = string }
variable "subnet_ids"    { type = list(string) }
variable "security_group_ids" { type = list(string) }

resource "aws_lb" "monitoring" {
  name               = "${var.project_name}-${var.environment}-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = var.security_group_ids
  subnets            = var.subnet_ids

  enable_deletion_protection = false

  tags = {
    Name        = "${var.project_name}-${var.environment}-alb"
    Project     = var.project_name
    Environment = var.environment
  }
}

# ── Target Group: Grafana ──────────────────────────────────────────────────────
resource "aws_lb_target_group" "grafana" {
  name        = "${var.project_name}-${var.environment}-tg-grafana"
  port        = 3000
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "instance"

  health_check {
    enabled             = true
    path                = "/api/health"
    port                = "3000"
    protocol            = "HTTP"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 3
    unhealthy_threshold = 3
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-tg-grafana"
    Project     = var.project_name
    Environment = var.environment
  }
}

# ── Target Group: Prometheus ───────────────────────────────────────────────────
resource "aws_lb_target_group" "prometheus" {
  name        = "${var.project_name}-${var.environment}-tg-prometheus"
  port        = 9090
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "instance"

  health_check {
    enabled             = true
    path                = "/-/healthy"
    port                = "9090"
    protocol            = "HTTP"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 3
    unhealthy_threshold = 3
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-tg-prometheus"
    Project     = var.project_name
    Environment = var.environment
  }
}

# ── Listener for HTTP (Grafana - Port 80) ──────────────────────────────────────
resource "aws_lb_listener" "grafana" {
  load_balancer_arn = aws_lb.monitoring.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.grafana.arn
  }
}

# ── Listener for Prometheus (Port 9090) ────────────────────────────────────────
resource "aws_lb_listener" "prometheus" {
  load_balancer_arn = aws_lb.monitoring.arn
  port              = 9090
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.prometheus.arn
  }
}

# ── Outputs ───────────────────────────────────────────────────────────────────
output "dns_name" {
  value = aws_lb.monitoring.dns_name
}

output "grafana_tg_arn" {
  value = aws_lb_target_group.grafana.arn
}

output "prometheus_tg_arn" {
  value = aws_lb_target_group.prometheus.arn
}
