# IAM Module

This module creates IAM roles and instance profiles for EC2 instances with appropriate permissions for CloudWatch Logs, Systems Manager, and other AWS services.

## Overview

The IAM module provides:
- IAM role with EC2 assume role policy
- Instance profile for attaching to EC2 instances
- Pre-configured managed policies for SSM and CloudWatch Logs
- Support for adding custom policies

## Variables

| Name | Type | Required | Default | Description |
|------|------|----------|---------|-------------|
| `role_name` | string | Yes | - | Name of the IAM role |

## Outputs

| Name | Description |
|------|-------------|
| `role_name` | IAM role name |
| `role_arn` | IAM role ARN |
| `instance_profile_name` | Instance profile name |

## Example Usage

```hcl
module "iam" {
  source    = "./Modules/iam"
  role_name = "ec2-app-role"
}

# Use in EC2 instance
resource "aws_instance" "app" {
  ami                    = "ami-xxxxxxxxx"
  instance_type          = "t3.micro"
  iam_instance_profile   = module.iam.instance_profile_name
}

# Use in Auto Scaling Group
module "asg" {
  source                = "./Modules/asg"
  instance_profile_name = module.iam.instance_profile_name
  # ... other configuration
}
```

## Included Permissions

### 1. Systems Manager (SSM) Access
**Policy:** `AmazonSSMManagedInstanceCore`

**Allows EC2 instances to:**
- Connect via AWS Systems Manager Session Manager
- Execute commands without SSH access
- Access Parameter Store
- Run maintenance operations

**Benefits:**
- ✅ No SSH keys to manage
- ✅ Audited access through CloudTrail
- ✅ Secure session with encryption
- ✅ Works from AWS Console or CLI

### 2. CloudWatch Logs Access
**Policy:** `CloudWatchAgentServerPolicy`

**Allows EC2 instances to:**
- Write logs to CloudWatch
- Create log groups and streams
- Publish metrics to CloudWatch

**Use Cases:**
- Application logging
- System logs
- Custom metrics
- Log analysis and retention

## Trust Relationship

The role allows the EC2 service to assume it:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "ec2.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
```

## Files

- `role.tf` - IAM role and assume role policy
- `instance_profile.tf` - Instance profile resource
- `variables.tf` - Input variables
- `outputs.tf` - Output values

## Extending the Role

### Add S3 Access

```hcl
resource "aws_iam_role_policy_attachment" "ec2_s3" {
  role       = aws_iam_role.ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess"
}
```

### Add Custom Inline Policy

```hcl
resource "aws_iam_role_policy" "custom_policy" {
  name   = "custom-policy"
  role   = aws_iam_role.ec2_role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue"
        ]
        Resource = "arn:aws:secretsmanager:*:*:secret:my-secret-*"
      }
    ]
  })
}
```

### Add DynamoDB Access

```hcl
resource "aws_iam_role_policy_attachment" "ec2_dynamodb" {
  role       = aws_iam_role.ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonDynamoDBReadOnlyAccess"
}
```

## Using SSM Session Manager

### Prerequisites
- EC2 instance must have IAM role with SSM policy (included)
- EC2 instance must have outbound internet access
- AWS CLI v2 with session-manager-plugin installed

### Connect to Instance

```powershell
# Get instance ID
aws ec2 describe-instances --region us-east-2 \
  --filters "Name=tag:aws:autoscaling:groupName,Values=app-asg"

# Start session
aws ssm start-session --target i-xxxxxxxxx --region us-east-2

# Run command
aws ssm send-command --instance-ids i-xxxxxxxxx \
  --document-name "AWS-RunShellScript" \
  --parameters 'commands=["curl localhost:8080/health"]'
```

## CloudWatch Logs Setup

### View Logs from EC2

```powershell
# List log groups
aws logs describe-log-groups --region us-east-2

# View log stream
aws logs describe-log-streams \
  --log-group-name "/aws/ec2/python-api" \
  --region us-east-2

# Get log events
aws logs get-log-events \
  --log-group-name "/aws/ec2/python-api" \
  --log-stream-name "i-xxxxxxxxx" \
  --region us-east-2
```

### Tail Logs in Real-time

```powershell
aws logs tail "/aws/ec2/python-api" --follow --region us-east-2
```

## Security Best Practices

1. **Least Privilege**: Role only has minimum required permissions
2. **Service-Specific**: EC2 can only assume this role (not other services)
3. **Regular Audit**: Review attached policies quarterly
4. **Immutable Policies**: Use managed policies when possible
5. **No Secrets in User Data**: Use Parameter Store or Secrets Manager

## Troubleshooting

### EC2 Cannot Write to CloudWatch

**Check role attachment:**
```powershell
aws ec2 describe-instances --instance-ids i-xxxxxxxxx \
  --query 'Reservations[0].Instances[0].IamInstanceProfile'
```

**Check role policies:**
```powershell
aws iam list-attached-role-policies --role-name ec2-app-role
aws iam list-role-policies --role-name ec2-app-role
```

### SSM Session Not Working

**Verify role has SSM policy:**
```powershell
aws iam list-attached-role-policies --role-name ec2-app-role | grep SSM
```

**Check EC2 instance security group allows egress to SSM endpoints**

## Compliance & Standards

- ✅ SOC 2: Fine-grained access control
- ✅ PCI DSS: No long-term credentials on instance
- ✅ HIPAA: Audit trail via CloudTrail
- ✅ GDPR: No data stored in IAM

## Cost Considerations

- IAM roles: No additional cost
- Instance profiles: No additional cost
- CloudWatch Logs: $0.50 per GB ingested
- Systems Manager Sessions: No additional cost (included with EC2)
