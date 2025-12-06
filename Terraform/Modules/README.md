# Terraform Infrastructure Modules

This directory contains reusable Terraform modules for building AWS infrastructure.

## Directory Structure

```
Modules/
├── compute/          # EC2 instance resources
├── elb-alb/          # Application Load Balancer
├── iam/              # IAM roles and policies
├── nat/              # NAT Gateway for private subnets
├── Network/          # VPC, Subnets, Routing
├── sg/               # Security Groups
└── asg/              # Auto Scaling Group & Launch Template
```

## Modules Overview

### Network Module (`Network/`)
Creates VPC, public subnets, private subnets, and routing configuration.

**Key Resources:**
- VPC with CIDR block
- Public subnets across multiple AZs
- Private subnets across multiple AZs
- Route tables and routes
- NAT Gateway support for private subnet internet access

**Outputs:**
- `vpc_id`, `vpc_name`
- `public_subnets_id`, `private_subnets_id`
- `private_route_table_id`

---

### Security Groups Module (`sg/`)
Manages security groups for ALB and EC2 instances.

**Key Resources:**
- `alb_sg`: Allows HTTP (80) and HTTPS (443) from internet
- `ec2_sg`: Allows traffic only from ALB SG on ports 80 and 8080
- `allow_all`: Legacy SG for flexible port management

**Outputs:**
- `alb_sg_id`, `ec2_sg_id`, `ec2_sg_name`

---

### IAM Module (`iam/`)
Creates IAM roles and instance profiles for EC2 instances.

**Key Resources:**
- IAM role with assume role policy for EC2
- IAM instance profile
- Managed policies: SSM, CloudWatch Logs

**Outputs:**
- `role_name`, `instance_profile_name`

---

### ELB/ALB Module (`elb-alb/`)
Application Load Balancer with listeners and target group.

**Key Resources:**
- Application Load Balancer (ALB)
- Target Group with health checks
- HTTP listener (always enabled)
- HTTPS listener (optional - only if certificate_arn provided)

**Outputs:**
- `lb_dns_name`, `target_group_arn`

---

### ASG Module (`asg/`)
Auto Scaling Group with Launch Template for EC2 instances.

**Key Resources:**
- Launch Template with user data support
- Auto Scaling Group with health check configuration

**Outputs:**
- ASG name and ARN

---

### NAT Module (`nat/`)
NAT Gateway for enabling internet access from private subnets.

**Key Resources:**
- NAT Gateway in public subnet
- Routes in private route table

---

## Module Usage Example

```hcl
module "network" {
  source             = "./Modules/Network"
  vpc_cidr           = "10.90.0.0/16"
  vpc_name           = "prod-vpc"
  environment        = "Production"
  public_cidr_block  = ["10.90.1.0/24", "10.90.2.0/24"]
  private_cidr_block = ["10.90.10.0/24", "10.90.20.0/24"]
  azs                = ["us-east-2a", "us-east-2b"]
}

module "sg" {
  source      = "./Modules/sg"
  vpc_id      = module.network.vpc_id
  vpc_name    = module.network.vpc_name
  environment = "Production"
  service_ports = ["80", "443", "8080", "22"]
}

module "iam" {
  source    = "./Modules/iam"
  role_name = "ec2-app-role"
}

module "alb" {
  source         = "./Modules/elb-alb"
  alb_name       = "app-alb"
  tg_name        = "app-tg"
  vpc_id         = module.network.vpc_id
  public_subnets = module.network.public_subnets_id
  alb_sg_id      = module.sg.alb_sg_id
}

module "asg" {
  source                = "./Modules/asg"
  lt_name               = "app-lt"
  ami_id                = "ami-xxxxxxxxx"
  instance_type         = "t3.micro"
  instance_profile_name = module.iam.instance_profile_name
  ec2_sg_id             = module.sg.ec2_sg_id
  private_subnets       = module.network.private_subnets_id
  min_size              = 2
  max_size              = 5
  desired_capacity      = 2
  target_group_arn      = module.alb.target_group_arn
}
```

## Best Practices

1. **Tagging**: Always include environment and owner tags for resource management
2. **State Management**: Use remote S3 backend for team collaboration
3. **Security**: Never commit sensitive data; use tfvars files and AWS Secrets Manager
4. **Variables**: Use default values where appropriate to simplify usage
5. **Documentation**: Keep README files updated with module changes
