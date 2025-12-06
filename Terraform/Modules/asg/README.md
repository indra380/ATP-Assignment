# Auto Scaling Group (ASG) Module

This module creates an Auto Scaling Group with Launch Template for automatically scaling EC2 instances based on demand.

## Overview

The ASG module provides:
- Launch Template with EC2 configuration
- Auto Scaling Group for automatic scaling
- Integration with Application Load Balancer
- CloudWatch-based scaling policies support
- User data script execution on instance launch

## Variables

| Name | Type | Required | Default | Description |
|------|------|----------|---------|-------------|
| `lt_name` | string | Yes | - | Launch template name prefix |
| `ami_id` | string | Yes | - | EC2 AMI ID |
| `instance_type` | string | Yes | - | EC2 instance type (t3.micro, t3.small, etc.) |
| `instance_profile_name` | string | Yes | - | IAM instance profile name |
| `ec2_sg_id` | string | Yes | - | Security group ID for EC2 instances |
| `user_data` | string | No | "" | User data script (base64 encoded) |
| `asg_name` | string | Yes | - | Auto Scaling Group name |
| `private_subnets` | list(string) | Yes | - | Private subnets for EC2 instances |
| `min_size` | number | Yes | - | Minimum number of instances |
| `max_size` | number | Yes | - | Maximum number of instances |
| `desired_capacity` | number | Yes | - | Desired number of instances |
| `target_group_arn` | string | Yes | - | ALB target group ARN |
| `asg_tags` | list(map(string)) | No | [] | Additional tags for instances |

## Outputs

| Name | Description |
|------|-------------|
| `asg_id` | Auto Scaling Group ID |
| `asg_arn` | Auto Scaling Group ARN |
| `launch_template_id` | Launch Template ID |

## Example Usage

```hcl
module "asg" {
  source                = "./Modules/asg"
  lt_name               = "app-lt"
  ami_id                = "ami-0f5fcdfbd140e4ab7"  # Amazon Linux 2
  instance_type         = "t3.micro"
  instance_profile_name = module.iam.instance_profile_name
  ec2_sg_id             = module.sg.ec2_sg_id
  user_data             = file("../Scripts/user_data.sh")
  asg_name              = "app-asg"
  private_subnets       = module.network.private_subnets_id
  min_size              = 2
  max_size              = 5
  desired_capacity      = 2
  target_group_arn      = module.alb.target_group_arn
  asg_tags              = []
}
```

## Architecture

```
Auto Scaling Group
├── Desired Capacity: 2 instances
├── Min Size: 2 instances (always running)
├── Max Size: 5 instances (scaling limit)
└── Instances distributed across private subnets:
    ├── Instance 1 (Subnet A) → ALB Target Group
    ├── Instance 2 (Subnet B) → ALB Target Group
    └── (Up to 5 total with scaling)
```

## Launch Template

The Launch Template defines EC2 instance configuration:

### Configuration Elements

```hcl
resource "aws_launch_template" "app_lt" {
  name_prefix   = "app-lt"
  image_id      = "ami-0f5fcdfbd140e4ab7"
  instance_type = "t3.micro"
  
  iam_instance_profile {
    name = "ec2-app-role-profile"
  }
  
  vpc_security_group_ids = ["sg-xxxxxxxxx"]
  
  user_data = base64encode(file("user_data.sh"))
}
```

**Elements:**
- **AMI ID:** Operating system and pre-installed software
- **Instance Type:** Hardware resources (vCPU, Memory)
- **IAM Profile:** Permissions for AWS API access
- **Security Groups:** Network access rules
- **User Data:** Bootstrap script executed on launch

## Auto Scaling Group

### Scaling Policy

**Current Configuration:**
- Min Size: 2 (minimum always running)
- Max Size: 5 (maximum allowed)
- Desired Capacity: 2 (target state)

**Health Check:**
- Type: EC2 (AWS will replace unhealthy instances)
- Grace Period: 300 seconds (5 minutes to boot)

### Scaling Behavior

```
Load Increase
    |
    v
ALB detects healthy instances
    |
    v
Can create more instances (up to max_size=5)
    |
    v
New instances launch from template
    |
    v
Health check passes
    |
    v
Added to target group
```

## User Data Script

The user data script runs on EC2 instance startup:

```bash
#!/bin/bash
set -e

# Install Python 3
apt-get update
apt-get install -y python3

# Create Python API
cat > /opt/app.py <<EOF
# Python REST API code
EOF

# Create systemd service
cat > /etc/systemd/system/python-api.service <<EOF
[Unit]
Description=Simple Python REST API
After=network.target

[Service]
ExecStart=/usr/bin/python3 /opt/app.py
Restart=always

[Install]
WantedBy=multi-user.target
EOF

# Start service
systemctl daemon-reload
systemctl enable python-api.service
systemctl start python-api.service
```

**Execution:**
1. Runs as root user
2. Exits on first error (set -e)
3. Must complete before instance is ready

## Instance Metadata

Access instance metadata from EC2:

```bash
# Get instance ID
curl http://169.254.169.254/latest/meta-data/instance-id

# Get availability zone
curl http://169.254.169.254/latest/meta-data/placement/availability-zone

# Get region
curl http://169.254.169.254/latest/dynamic/instance-identity/document | grep region
```

## Files

- `asg.tf` - Launch Template and Auto Scaling Group resources
- `variables.tf` - Input variables
- `outputs.tf` - Output values (if needed)

## Scaling Operations

### Manual Scale Up

```powershell
aws autoscaling set-desired-capacity \
  --auto-scaling-group-name app-asg \
  --desired-capacity 4 \
  --region us-east-2
```

### Manual Scale Down

```powershell
aws autoscaling set-desired-capacity \
  --auto-scaling-group-name app-asg \
  --desired-capacity 2 \
  --region us-east-2
```

### View Current Capacity

```powershell
aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names app-asg \
  --region us-east-2 \
  --query 'AutoScalingGroups[0].[MinSize,DesiredCapacity,MaxSize]'
```

## Adding Auto Scaling Policies

### Scale Up Policy (Add Capacity)

```hcl
resource "aws_autoscaling_policy" "scale_up" {
  name                   = "app-asg-scale-up"
  scaling_adjustment     = 1
  adjustment_type        = "ChangeInCapacity"
  cooldown               = 300
  autoscaling_group_name = aws_autoscaling_group.app_asg.name
}

resource "aws_cloudwatch_metric_alarm" "cpu_high" {
  alarm_name          = "app-asg-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = 70
  alarm_actions       = [aws_autoscaling_policy.scale_up.arn]
}
```

### Scale Down Policy (Remove Capacity)

```hcl
resource "aws_autoscaling_policy" "scale_down" {
  name                   = "app-asg-scale-down"
  scaling_adjustment     = -1
  adjustment_type        = "ChangeInCapacity"
  cooldown               = 300
  autoscaling_group_name = aws_autoscaling_group.app_asg.name
}

resource "aws_cloudwatch_metric_alarm" "cpu_low" {
  alarm_name          = "app-asg-cpu-low"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 5
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = 30
  alarm_actions       = [aws_autoscaling_policy.scale_down.arn]
}
```

## Monitoring

### View ASG Events

```powershell
aws autoscaling describe-scaling-activities \
  --auto-scaling-group-name app-asg \
  --region us-east-2 \
  --max-records 10
```

### CloudWatch Metrics

```powershell
# CPU Utilization
aws cloudwatch get-metric-statistics \
  --namespace AWS/EC2 \
  --metric-name CPUUtilization \
  --dimensions Name=AutoScalingGroupName,Value=app-asg \
  --start-time 2024-01-01T00:00:00Z \
  --end-time 2024-01-02T00:00:00Z \
  --period 300 \
  --statistics Average,Maximum
```

### List Instances in ASG

```powershell
aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names app-asg \
  --region us-east-2 \
  --query 'AutoScalingGroups[0].Instances[*].[InstanceId,HealthStatus]'
```

## Troubleshooting

### Instances Not Launching

**Check launch template:**
```powershell
aws ec2 describe-launch-template-versions \
  --launch-template-name app-lt \
  --region us-east-2
```

**Check IAM permissions:**
```powershell
aws iam get-role --role-name ec2-app-role
```

### Instances Unhealthy

**Check instance logs:**
```bash
aws ec2 get-console-output --instance-id i-xxxxxxxxx --region us-east-2
```

**Check security groups:**
```powershell
aws ec2 describe-security-groups --group-ids sg-xxxxxxxxx --region us-east-2
```

### User Data Script Failed

**View instance system log:**
1. Go to EC2 Console
2. Select instance
3. Click "Monitor and troubleshoot"
4. View "System log"

## Instance Types

### Common for Web Applications

| Type | vCPU | Memory | Use Case |
|------|------|--------|----------|
| t3.nano | 2 | 0.5 GB | Testing, very light traffic |
| t3.micro | 2 | 1 GB | Low-traffic, burstable workloads |
| t3.small | 2 | 2 GB | Small applications |
| t3.medium | 2 | 4 GB | Medium applications |
| m6i.large | 2 | 8 GB | General purpose, production |

**Recommendation:** Start with t3.micro for testing, upgrade to m6i.large for production

## Cost Optimization

1. **Use Spot Instances:** 70% cheaper
   ```hcl
   lifecycle {
     create_before_destroy = true
   }
   # Add spot price in launch template
   ```

2. **Right-Sizing:** Use smaller instances if possible
3. **Scheduled Scaling:** Scale down during off-hours
4. **Reserved Instances:** For baseline capacity

## Security Considerations

- ✅ EC2 instances in private subnets
- ✅ IAM role with least privilege
- ✅ User data runs as root (be careful with scripts)
- ✅ Instances replaced if unhealthy
- ⚠️ Ensure user data doesn't expose credentials
