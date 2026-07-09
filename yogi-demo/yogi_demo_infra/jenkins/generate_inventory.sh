#!/bin/bash
set -e

TF_DIR="../terraform/environments/prod"
ANSIBLE_DIR="../ansible"

echo "=== Fetching details from Terraform outputs ==="
BASTION_IP=$(terraform -chdir="$TF_DIR" output -raw bastion_public_ip)
ASG_NAME=$(terraform -chdir="$TF_DIR" output -raw asg_name)
AWS_REGION=$(terraform -chdir="$TF_DIR" output -raw aws_region 2>/dev/null || echo "us-east-1")

echo "Bastion Host IP: $BASTION_IP"
echo "Auto Scaling Group: $ASG_NAME"
echo "AWS Region: $AWS_REGION"

echo "=== Querying ASG instances private IPs ==="
INSTANCE_IPS=$(aws ec2 describe-instances \
  --region "$AWS_REGION" \
  --filters "Name=tag:aws:autoscaling:groupName,Values=$ASG_NAME" "Name=instance-state-name,Values=running" \
  --query "Reservations[*].Instances[*].PrivateIpAddress" \
  --output text)

if [ -z "$INSTANCE_IPS" ]; then
  echo "Error: No running instances found in ASG $ASG_NAME"
  exit 1
fi

echo "Found running instances with IPs:"
echo "$INSTANCE_IPS"

echo "=== Generating Ansible Inventory ==="
cat <<EOF > "$ANSIBLE_DIR/inventory.ini"
[monitoring]
$(echo "$INSTANCE_IPS" | tr ' ' '\n')

[monitoring:vars]
ansible_user=ubuntu
ansible_ssh_private_key_file=~/.ssh/id_rsa
EOF
echo "Created $ANSIBLE_DIR/inventory.ini"

echo "=== Generating ansible.cfg with Bastion Proxy ==="
cat <<EOF > "$ANSIBLE_DIR/ansible.cfg"
[defaults]
inventory = inventory.ini
host_key_checking = False
retry_files_enabled = False
forks = 10

[ssh_connection]
ssh_args = -o ProxyCommand="ssh -W %h:%p -q ubuntu@$BASTION_IP -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null" -o ControlMaster=auto -o ControlPersist=60s
pipelining = True
EOF
echo "Created $ANSIBLE_DIR/ansible.cfg"
echo "=== Setup inventory and config successfully ==="
