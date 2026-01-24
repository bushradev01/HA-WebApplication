# Project 3: High Availability Web Application on AWS

**Author:** Abiha Nadeem, Bushra Ashraf, Khadija Malik  
**Roll Number:** 2023-BSE-001, 2023-BSE-015, 2023-BSE-030  
**Course:** Cloud Computing

## 📋 Project Overview

This project demonstrates the deployment of a highly available web application infrastructure on AWS using Infrastructure as Code (IaC) principles. The architecture includes:

- Multi-AZ deployment across two Availability Zones
- Nginx load balancer with SSL termination and caching
- Three backend web servers (2 primary + 1 backup)
- Automated monitoring and health checks
- Infrastructure provisioning with Terraform
- Configuration management with Ansible

## 🏗️ Architecture

```
┌───────────────────────────────────────────────────────────────┐
│                        End Users (Clients)                    │
└───────────────────────────────┬───────────────────────────────┘
                                │
                                │ HTTPS (443) / HTTP (80 → 443)
                                ▼
                    ┌──────────────────────────┐
                    │   Nginx Load Balancer    │
                    │   (EC2 in Public Subnet) │
                    │ - SSL Termination        │
                    │ - Reverse Proxy          │
                    │ - Caching                │
                    │ - Monitoring Script      │
                    └────────────┬─────────────┘
                                 │
                                 │ HTTP (80) - Private Traffic
                                 ▼
            ┌──────────────────────────────────────────────┐
            │                Backend Tier (EC2)            │
            │  web-1 (AZ-a)  web-2 (AZ-b)   web-3 (backup) │
            │  - Nginx serving app content                 │
            │  - /health endpoint                          │
            └──────────────────────────────────────────────┘
```

## 📁 Repository Structure

```
Project-3-HA-WebApp/
├── README.md
├── .gitignore
├── terraform/                    # Infrastructure as Code
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── locals.tf
│   ├── terraform.tfvars.example
│   └── modules/
│       ├── network/              # VPC, Subnets, IGW, Route Tables
│       ├── security/             # Security Groups
│       └── ec2/                  # EC2 Instances
├── ansible/                      # Configuration Management
│   ├── ansible.cfg
│   ├── inventory/
│   │   └── hosts.ini
│   ├── group_vars/
│   │   └── all.yml
│   ├── playbooks/
│   │   ├── configure-backends.yml
│   │   ├── configure-lb.yml
│   │   ├── deploy-app.yml
│   │   ├── update-app-rolling.yml
│   │   └── verify-health.yml
│   └── roles/
│       ├── backend_nginx/        # Backend web server configuration
│       ├── lb_nginx/             # Load balancer configuration
│       ├── monitoring/           # Health check monitoring
│       └── common/               # Common server setup
├── app/                          # Web Application
│   └── static/
│       ├── index.html
│       └── assets/
├── docs/                         # Documentation
│   ├── architecture.md
│   ├── ha-testing-guide.md
│   ├── ssl-configuration.md
│   ├── caching-testing.md
│   ├── monitoring.md
│   └── troubleshooting.md
└── screenshots/                  # Project screenshots
```

## 🌿 Git Branching Strategy

This project follows a structured branching model:

```
main (stable, production-ready)
├── staging (integration testing)
│   └── dev (active development)
└── feature/* (new features/experiments)
```

### Branch Descriptions

- **main**: Stable version for final submission
- **staging**: Integration testing before merging to main
- **dev**: Active development and testing
- **feature/***: Individual features or experiments

### Workflow

1. Create feature branches from `dev`
2. Test changes in `dev` branch
3. Merge to `staging` for integration testing
4. Merge to `main` for final submission

## 🚀 Prerequisites

- AWS Account with appropriate IAM permissions
- AWS CLI configured
- Terraform >= 1.0
- Ansible >= 2.9
- Git & GitHub CLI
- SSH key pair for EC2 access

## 📦 Deployment Steps

### 1. Infrastructure Provisioning (Terraform)

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values
terraform init
terraform plan
terraform apply
```

### 2. Configuration Management (Ansible)

```bash
cd ansible
# Update inventory/hosts.ini with EC2 IPs from Terraform outputs
ansible-playbook playbooks/configure-backends.yml
ansible-playbook playbooks/configure-lb.yml
ansible-playbook playbooks/deploy-app.yml
```

### 3. Verification

```bash
# Verify health checks
ansible-playbook playbooks/verify-health.yml

# Test the application
curl -k https://<load-balancer-ip>
```

## ✅ Key Features

- **High Availability**: Multi-AZ deployment with automatic failover
- **SSL/TLS**: Self-signed certificate with SSL termination at load balancer
- **Caching**: Nginx proxy caching for improved performance
- **Monitoring**: Automated health checks with logging
- **Backup Server**: Automatic activation when primary servers fail
- **Rolling Updates**: Zero-downtime application updates
- **Security**: Layered security groups with principle of least privilege

## 🧪 Testing

Refer to the following documentation for testing procedures:

- [HA Testing Guide](docs/ha-testing-guide.md) - Failover and backup server testing
- [Caching Testing](docs/caching-testing.md) - Cache verification
- [SSL Configuration](docs/ssl-configuration.md) - SSL/TLS setup and testing
- [Monitoring](docs/monitoring.md) - Health check monitoring

## 📚 Documentation

Detailed documentation is available in the `docs/` directory:

- **architecture.md**: Detailed architecture design and components
- **ha-testing-guide.md**: High availability testing procedures
- **ssl-configuration.md**: SSL/TLS configuration details
- **caching-testing.md**: Caching configuration and testing
- **monitoring.md**: Monitoring setup and log analysis
- **troubleshooting.md**: Common issues and solutions

## 🔧 Technologies Used

- **AWS Services**: VPC, EC2, IAM
- **Infrastructure as Code**: Terraform
- **Configuration Management**: Ansible
- **Web Server**: Nginx
- **Scripting**: Bash
- **Version Control**: Git & GitHub

## 📝 License

This project is created for educational purposes as part of the Cloud Computing course.

## 🙏 Acknowledgments

Course materials and guidance from the Cloud Computing course.

---

**Status**: In Development  
**Last Updated**: 24-01-2026