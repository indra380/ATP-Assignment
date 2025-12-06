# DevOps Assignment: One-Click Deployment

A complete AWS infrastructure deployment solution that sets up a REST API server running on private EC2 instances behind an Application Load Balancer using Terraform.

## 🏗️ Architecture

```
Internet
    │
    ↓
[Internet Gateway]
    │
    ├─→ [ALB in Public Subnets] ←─ HTTP/HTTPS (80/443)
    │        │
    │        ↓
    │   [Target Group]
    │        │
    │        ↓
    │   [Auto Scaling Group]
    │        │
    │        ↓
    │   [EC2 Instances in Private Subnets] - Port 8080
    │        │
    │        ↓
    └─→ [NAT Gateway] ←─ Outbound traffic
```

## ✨ Features

- **VPC** with 2 public and 2 private subnets across multiple AZs
- **Internet Gateway** for public subnet access
- **NAT Gateway** for private subnet egress
- **Application Load Balancer** with HTTP/HTTPS listener
- **Auto Scaling Group** (min: 2, max: 5, desired: 2)
- **EC2 instances** in private subnets (no public IPs)
- **Security Groups**:
  - ALB SG: allows HTTP/HTTPS from internet
  - EC2 SG: allows traffic only from ALB SG
- **IAM Role** with SSM and CloudWatch Logs permissions
- **Python REST API** running on port 8080
  - `GET /` → "Hello from Python REST API!"
  - `GET /health` → "ok"

## 📋 Prerequisites

1. **AWS Account** with appropriate permissions
2. **Terraform** installed (v1.0+)
3. **AWS Credentials** configured:
   ```powershell
   aws configure
   ```
4. **Bash** environment (Git Bash on Windows, or WSL)

## 🚀 Quick Start - One-Click Deploy

### Option 1: Using Scripts (Recommended)

```bash
# Deploy entire infrastructure
bash scripts/deploy.sh

# Test the deployment
bash scripts/test.sh

# Destroy infrastructure when done
bash scripts/destroy.sh
```

### Option 2: Manual Terraform Commands

```bash
cd Terraform/Modules-Dev-Code-Dev
terraform init
terraform apply -auto-approve
```

## 📂 Project Structure

```
.
├── app/
│   └── server.py              # Python REST API server
├── scripts/
│   ├── deploy.sh              # One-click deployment script
│   ├── destroy.sh             # Infrastructure teardown script
│   └── test.sh                # API testing script
├── Terraform/
│   ├── Modules/               # Reusable Terraform modules
│   │   ├── Network/           # VPC, subnets, routing
│   │   ├── sg/                # Security groups
│   │   ├── iam/               # IAM roles and policies
│   │   ├── elb-alb/           # Application Load Balancer
│   │   ├── asg/               # Auto Scaling Group
│   │   └── nat/               # NAT Gateway
│   ├── Modules-Dev-Code-Dev/  # Main configuration
│   │   ├── provider.tf
│   │   ├── backend.tf
│   │   ├── variables.tf
│   │   ├── terraform.tfvars
│   │   ├── network.tf
│   │   ├── sg.tf
│   │   ├── iam.tf
│   │   ├── alb-alb.tf
│   │   ├── asg.tf
│   │   └── outputs.tf
│   └── Scripts/
│       └── User_data.sh       # EC2 instance initialization
└── README.md
```

## 🧪 Testing

### Automated Testing

```bash
bash scripts/test.sh
```

This script will:
1. Retrieve the ALB DNS name from Terraform output
2. Test `GET /` endpoint
3. Test `GET /health` endpoint
4. Verify both return HTTP 200

### Manual Testing

After deployment, get the ALB DNS:

```bash
cd Terraform/Modules-Dev-Code-Dev
terraform output alb_dns_name
```

Test endpoints:

```bash
# Test root endpoint
curl http://<ALB_DNS_NAME>/

# Test health endpoint
curl http://<ALB_DNS_NAME>/health
```

Expected responses:
- `/` → "Hello from Python REST API!"
- `/health` → "ok"

## 🔧 Configuration

### Default Settings

Located in `Terraform/Modules-Dev-Code-Dev/terraform.tfvars`:

```hcl
aws_region = "us-east-2"
env        = "Production"
```

### Customization

You can modify:
- **Region**: Change `aws_region` in `terraform.tfvars`
- **Instance Type**: Update `instance_type` in `asg.tf`
- **ASG Size**: Modify `min_size`, `max_size`, `desired_capacity` in `asg.tf`
- **CIDR Blocks**: Update in `network.tf`

## 🔐 Security Best Practices

✅ **Implemented**:
- EC2 instances in private subnets (no public IPs)
- Security groups with minimal required access
- IAM roles with least privilege (SSM, CloudWatch only)
- No hardcoded credentials
- No SSH access (use SSM Session Manager instead)

### Accessing EC2 Instances

Use AWS Systems Manager Session Manager:

```bash
aws ssm start-session --target <instance-id>
```

## 🗑️ Teardown

### Important: Avoid AWS Charges

Always destroy resources when done:

```bash
bash scripts/destroy.sh
```

Or manually:

```bash
cd Terraform/Modules-Dev-Code-Dev
terraform destroy -auto-approve
```

This will remove all created resources:
- EC2 instances
- Auto Scaling Group
- Load Balancer
- NAT Gateway
- VPC and subnets
- Security Groups
- IAM roles

## 📊 Terraform State

State is stored remotely in S3:
- **Bucket**: `devops30terraformstate`
- **Region**: `us-east-2`
- **Key**: `terraform/dev/Dev.tfstate`

Backend configuration is in `Terraform/Modules-Dev-Code-Dev/backend.tf`

## 📸 Screenshots

After deployment, capture:
1. **ALB** - Load Balancer dashboard showing healthy status
2. **Target Group** - Showing 2 healthy targets
3. **EC2 Instances** - Running in private subnets
4. **API Test** - curl responses from `/` and `/health`
5. **Security Groups** - ALB SG and EC2 SG rules
6. **VPC** - Network topology

## 🐛 Troubleshooting

### Deployment fails with "state bucket not found"

Update the backend configuration in `backend.tf` or comment it out to use local state:

```hcl
# terraform {
#   backend "s3" {
#     ...
#   }
# }
```

### Health checks failing

1. Check EC2 instances are running: `terraform state list`
2. View user data logs: Connect via SSM and check `/var/log/cloud-init-output.log`
3. Verify security group allows ALB → EC2 on port 8080

### Cannot access ALB

1. Verify ALB is in public subnets: `terraform state show module.alb.aws_lb.app_alb`
2. Check ALB security group allows port 80/443
3. Ensure Internet Gateway is attached

## 📝 Assignment Requirements Checklist

- ✅ One-click deployment (`scripts/deploy.sh`)
- ✅ REST API with `/` and `/health` endpoints
- ✅ Python server on port 8080
- ✅ Private EC2 instances (no public IPs)
- ✅ NAT Gateway for internet access
- ✅ ALB in public subnets
- ✅ Target Group with health checks
- ✅ Auto Scaling Group
- ✅ Security Groups (ALB from internet, EC2 from ALB only)
- ✅ IAM Role (CloudWatch + SSM)
- ✅ No hardcoded secrets
- ✅ Minimal IAM permissions
- ✅ Teardown script (`scripts/destroy.sh`)
- ✅ Test script (`scripts/test.sh`)
- ✅ Complete README
- ⚠️ GitHub Actions workflow (optional - see below)

## 🔄 CI/CD with GitHub Actions (Optional)

A GitHub Actions workflow can be added for automated deployments. See `.github/workflows/deploy.yml` for implementation.

## 📞 Support

For issues or questions, check:
- Detailed module READMEs in `Terraform/Modules/*/README.md`
- Main configuration README in `Terraform/Modules-Dev-Code-Dev/README.md`

## 📄 License

This project is for educational/assignment purposes.
