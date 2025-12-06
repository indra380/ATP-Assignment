# Modules-Dev Configuration

This directory contains the main Terraform configuration for deploying the development environment infrastructure in AWS.

## Overview

This configuration orchestrates multiple modules to create a complete, production-ready infrastructure with:
- VPC with public and private subnets across multiple AZs
- Application Load Balancer (ALB) with HTTP/HTTPS support
- Auto Scaling Group of EC2 instances running a Python REST API
- Security Groups for ALB and EC2 with proper network isolation
- IAM roles with SSM and CloudWatch Logs permissions
- NAT Gateway for private subnet internet access

## Architecture

```
Internet
    |
    v
[ALB SG - Allow 80/443]
    |
    v
[Application Load Balancer]
    |
    v
[Target Group - Health Check /health]
    |
    v
[Auto Scaling Group]
    |
    v
[EC2 Instances in Private Subnets]
    |
    v
[Python REST API - Port 8080]
```

## Files

- `provider.tf` - AWS provider configuration
- `backend.tf` - S3 state backend (us-east-2)
- `variables.tf` - Input variables
- `terraform.tfvars` - Variable values
- `network.tf` - Network module configuration
- `sg.tf` - Security Group module configuration
- `iam.tf` - IAM module configuration
- `alb-alb.tf` - ALB module configuration
- `asg.tf` - Auto Scaling Group module configuration

## Prerequisites

1. **AWS Account** with appropriate permissions
2. **Terraform** installed (v1.0+)
3. **AWS Credentials** configured locally or via environment variables
4. **S3 Bucket** for backend state: `devops30terraformstate` (us-east-2)
5. **EC2 AMI** ID for your region (update in terraform.tfvars)

## Configuration

### Update terraform.tfvars

```hcl
aws_region = "us-east-2"
env        = "Production"
```

### Optional Variables

- `certificate_arn` - ACM certificate for HTTPS listener (leave null for HTTP only)
- `ami_id` - EC2 AMI ID (defaults to Amazon Linux 2)
- `instance_type` - EC2 instance type (defaults to t3.micro)
- `user_data` - User data script path (defaults to ../Scripts/user_data.sh)

## Deployment Steps

### Step 1: Initialize Terraform

```powershell
cd Modules-Dev-Code-Dev
terraform init
```

Expected output:
```
Terraform has been successfully configured!
```

### Step 2: Review the Plan

```powershell
terraform plan -out=tfplan
```

This will show:
- 28 resources to add
- Network infrastructure (VPC, subnets, routes)
- Security groups (ALB SG, EC2 SG)
- IAM roles and instance profiles
- ALB with target group
- Launch template and Auto Scaling Group

### Step 3: Deploy Infrastructure

```powershell
terraform apply tfplan
```

Or for automatic approval:
```powershell
terraform apply --auto-approve
```

**Deployment Time:** ~5-10 minutes

### Step 4: Verify Deployment

```powershell
terraform output
```

You should see:
- ALB DNS name
- Auto Scaling Group details
- VPC and subnet IDs

### Step 5: Test the API

1. Get ALB DNS name:
```powershell
terraform output -raw alb_dns_name
```

2. Test endpoints:
```powershell
# Root endpoint
curl http://<ALB-DNS>/

# Health check endpoint
curl http://<ALB-DNS>/health
```

Expected responses:
- `/` → "Hello from Python REST API!"
- `/health` → "ok"

## Monitoring

### CloudWatch Logs

```powershell
aws logs tail /aws/ec2/python-api --follow
```

### EC2 Instances

```powershell
aws ec2 describe-instances --region us-east-2 \
  --filters "Name=tag:aws:autoscaling:groupName,Values=app-asg"
```

### Auto Scaling Group

```powershell
aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names app-asg \
  --region us-east-2
```

## Destruction

### Remove All Infrastructure

```powershell
terraform destroy --auto-approve
```

**⚠️ Warning:** This will delete all resources. Ensure no production data is stored before destroying.

### Partial Destruction

To destroy only specific resources:
```powershell
terraform destroy -target=module.asg --auto-approve
```

## Troubleshooting

### Backend Error: Wrong Region

**Error:** `operation error S3: ListObjectsV2, StatusCode: 301, actual location "us-east-2"`

**Solution:** Update `backend.tf` region:
```hcl
backend "s3" {
  region = "us-east-2"
}
```

### Certificate Not Found for HTTPS

**Error:** `Error: Invalid value for input variable "certificate_arn"`

**Solution:** Either:
1. Leave `certificate_arn = null` (HTTP only)
2. Provide valid ACM certificate ARN in terraform.tfvars

### EC2 Instances Not Starting

**Possible causes:**
1. Invalid AMI ID for region
2. Insufficient EC2 capacity
3. IAM permissions issue

**Check:**
```powershell
aws ec2 describe-instances --region us-east-2 --query 'Reservations[*].Instances[*].[InstanceId,State.Name]'
```

### ALB Health Check Failing

**Check EC2 instance logs:**
```powershell
aws ssm start-session --target <instance-id> --region us-east-2
```

Then inside the session:
```bash
systemctl status python-api.service
journalctl -u python-api.service -f
```

## Scaling

### Manual Scale Up

```powershell
aws autoscaling set-desired-capacity \
  --auto-scaling-group-name app-asg \
  --desired-capacity 4 \
  --region us-east-2
```

### Update ASG Configuration

Edit `asg.tf` and modify:
```hcl
desired_capacity = 4  # Change from 2 to 4
max_size          = 10 # Increase capacity
```

Then apply:
```powershell
terraform apply --auto-approve
```

## Cost Estimation

```powershell
terraform plan -out=tfplan
# Costs vary by region and instance type
# t3.micro instances: ~$0.0104/hour
# ALB: ~$22/month + data processing costs
```

## Useful Commands

```powershell
# Show all outputs
terraform output

# Refresh state
terraform refresh

# Format code
terraform fmt -recursive

# Validate syntax
terraform validate

# Show specific resource
terraform state show module.asg.aws_autoscaling_group.app_asg

# List all resources
terraform state list
```

## Additional Resources

- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest)
- [AWS VPC Guide](https://docs.aws.amazon.com/vpc/)
- [Auto Scaling Group Documentation](https://docs.aws.amazon.com/autoscaling/)
- [Application Load Balancer Guide](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/)

## Support

For issues or questions:
1. Check Terraform logs: `TF_LOG=DEBUG terraform plan`
2. Review AWS CloudTrail for API errors
3. Check EC2 instance System Log in AWS Console

## Version

- Terraform: 1.0+
- AWS Provider: 5.0+
- Region: us-east-2
