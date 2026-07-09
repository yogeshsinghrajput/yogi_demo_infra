variable "project_name" { type = string }
variable "environment"  { type = string }
variable "ami_id"        { type = string }
variable "instance_type" { type = string; default = "t3.micro" }
variable "key_name"      { type = string }
variable "subnet_id"     { type = string }
variable "security_group_ids" { type = list(string) }

resource "aws_instance" "bastion" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  key_name               = var.key_name
  subnet_id              = var.subnet_id
  vpc_security_group_ids = var.security_group_ids

  associate_public_ip_address = true

  root_block_device {
    volume_size           = 10
    volume_type           = "gp3"
    delete_on_termination = true
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-bastion"
    Project     = var.project_name
    Environment = var.environment
  }
}

output "public_ip" {
  value = aws_instance.bastion.public_ip
}

output "id" {
  value = aws_instance.bastion.id
}
