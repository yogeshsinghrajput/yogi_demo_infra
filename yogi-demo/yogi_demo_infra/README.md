# AWS Observability Infrastructure: Grafana & Prometheus (Jenkins + Terraform + Ansible)

This repository provisions and configures a highly available, secure, and production-grade monitoring environment on AWS using a hybrid Infrastructure-as-Code and Configuration Management pattern.

## Architecture Highlights
- **VPC & Subnets**: Multi-AZ public and private subnets.
- **ALB (Application Load Balancer)**: Exposes Grafana (port 80) and Prometheus (port 9090).
- **Auto Scaling Group (ASG)**: Spans two private subnets running the monitoring instances.
- **EFS (Elastic File System)**: Shared persistent storage mounted to `/shared/grafana` and `/shared/prometheus` across both instances.
- **Bastion Host**: A jump box in the public subnet for secure administrative SSH access.
- **Separation of Concerns (Best Practice)**:
  - **Terraform + User Data (Infrastructure Bootstrapping)**: Provisions physical resources, mounts EFS storage to `/shared`, and installs runtime prerequisites like Python.
  - **Ansible (Configuration Management)**: Executed through the Bastion proxy to download, configure, and manage Prometheus, Grafana, and Node Exporters.
  - **Jenkins (Pipeline Orchestration)**: Runs Terraform, extracts private instance IPs, pings the Bastion host, and invokes Ansible.

---

## Directory Structure
```text
├── README.md
├── ansible/
│   ├── deploy.yml                 # Master playbook
│   └── roles/                     # Ansible roles (prometheus, grafana, node-exporter)
├── jenkins/
│   ├── Jenkinsfile                # CI/CD pipeline definition
│   └── generate_inventory.sh      # Script to extract dynamic resource IPs & configure SSH proxy
└── terraform/
    ├── modules/                   # Reusable modules (VPC, SG, Bastion, EFS, ALB, ASG)
    └── environments/
        └── prod/                  # Production configurations
```

---

## Prerequisites & Setup
1. **AWS Credentials**: Ensure your Jenkins agent or local runner has IAM permissions to create VPC, EC2, ALB, ASG, and EFS resources.
2. **SSH Key Pair**: Create an EC2 key pair named `your-key-pair-name` in the AWS console in the designated region (e.g. `us-east-1`).
3. **Terraform S3 Backend**: Set up an S3 bucket (e.g. `my-terraform-state-bucket`) and a DynamoDB lock table (`terraform-state-lock`) for Terraform state tracking. Update the backend block in `terraform/environments/prod/main.tf` if your naming differs.

---

## Deployment Steps

### Method 1: Using Jenkins (Recommended)
1. Point a Jenkins Multibranch Pipeline or Pipeline job to this repository.
2. Run the build. It contains the following parameters:
   - `ACTION`: Choose `apply` (to deploy or update), `plan` (dry-run), or `destroy` (tear down).
   - `USE_JENKINS_CREDS`: 
     - Set to `true` to use credential variables (`monitoring-ssh-key` and `grafana-admin-password`) saved in the Jenkins credential store.
     - Set to `false` (default) to run out-of-the-box (uses local `~/.ssh/id_rsa` on the runner and a default admin password).
3. Build the pipeline. It automatically:
   - Provisions all AWS resources using Terraform.
   - Generates the dynamic inventory and configures SSH proxy settings via the Bastion Host.
   - Deploys Prometheus, Grafana, and Node Exporter using Ansible.

### Method 2: Local Command Line Deployment
If you wish to deploy or test locally:
1. **Terraform Apply**:
   ```bash
   cd terraform/environments/prod
   terraform init
   terraform apply
   ```
2. **Generate Inventory**:
   ```bash
   cd ../../../jenkins
   ./generate_inventory.sh
   ```
3. **Ansible Playbook**:
   Ensure your SSH key is added (`ssh-add ~/.ssh/your-key.pem`). Run:
   ```bash
   cd ../ansible
   ansible-playbook -i inventory.ini deploy.yml --extra-vars "grafana_admin_password=YOUR_SECURE_PASSWORD"
   ```

---

## Accessing the Observability Dashboard
Once deployment finishes:
- **Grafana Dashboard**: `http://<ALB_DNS_NAME>:80` (Log in with `admin` and your configured password).
- **Prometheus UI**: `http://<ALB_DNS_NAME>:9090` (Allows query run and target verification).
- **Target Statuses**: Navigate to `http://<ALB_DNS_NAME>:9090/targets` in Prometheus to verify that node exporters are active and communicating.
