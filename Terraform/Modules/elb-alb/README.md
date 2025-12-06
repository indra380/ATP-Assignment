# ELB/ALB Module

This module creates an Application Load Balancer (ALB) with HTTP/HTTPS listeners and a target group for routing traffic to EC2 instances.

## Overview

The ALB module provides:
- Application Load Balancer for Layer 7 (application) routing
- Target group with health checks
- HTTP listener (always enabled)
- HTTPS listener (optional - only if certificate provided)
- Support for path-based and host-based routing

## Variables

| Name | Type | Required | Default | Description |
|------|------|----------|---------|-------------|
| `alb_name` | string | Yes | - | Name of the ALB |
| `tg_name` | string | Yes | - | Name of the target group |
| `vpc_id` | string | Yes | - | VPC ID |
| `public_subnets` | list(string) | Yes | - | Public subnets for ALB |
| `alb_sg_id` | string | Yes | - | Security group ID for ALB |
| `health_check_path` | string | No | "/health" | Health check endpoint path |
| `certificate_arn` | string | No | null | ACM certificate ARN for HTTPS |

## Outputs

| Name | Description |
|------|-------------|
| `lb_id` | ALB ID |
| `lb_arn` | ALB ARN |
| `lb_dns_name` | ALB DNS name (use this to access) |
| `lb_zone_id` | ALB zone ID (for Route53 aliases) |
| `target_group_arn` | Target group ARN |
| `target_group_id` | Target group ID |

## Example Usage

```hcl
module "alb" {
  source            = "./Modules/elb-alb"
  alb_name          = "app-alb"
  tg_name           = "app-tg"
  vpc_id            = module.network.vpc_id
  public_subnets    = module.network.public_subnets_id
  alb_sg_id         = module.sg.alb_sg_id
  health_check_path = "/health"
  certificate_arn   = null  # Leave null for HTTP only
}

# Connect to target group in Auto Scaling Group
module "asg" {
  source           = "./Modules/asg"
  target_group_arn = module.alb.target_group_arn
  # ... other configuration
}
```

## HTTP/HTTPS Configuration

### HTTP Only (Default)

```hcl
module "alb" {
  # ... other vars
  certificate_arn = null  # No HTTPS listener
}
```

**Result:**
- ✅ HTTP listener on port 80 enabled
- ❌ HTTPS listener not created
- Access: `http://<alb-dns>`

### HTTP + HTTPS

```hcl
module "alb" {
  # ... other vars
  certificate_arn = "arn:aws:acm:us-east-2:123456789012:certificate/xxxxx"
}
```

**Result:**
- ✅ HTTP listener on port 80 enabled
- ✅ HTTPS listener on port 443 enabled
- Access: `https://<alb-dns>`

## Health Check Configuration

The target group monitors EC2 instance health:

**Default Settings:**
- Path: `/health`
- Protocol: HTTP
- Port: 80
- Interval: 30 seconds
- Timeout: 5 seconds
- Healthy threshold: 2 consecutive successes
- Unhealthy threshold: 2 consecutive failures

### Customize Health Check

Edit `alb.tf` in the target group:

```hcl
resource "aws_lb_target_group" "app_tg" {
  # ... other config
  health_check {
    path                = "/api/health"  # Change path
    protocol            = "HTTP"
    matcher             = "200,301,302"  # Accept 200, 301, 302
    interval            = 15             # Check every 15 seconds
    timeout             = 3              # Wait 3 seconds for response
    healthy_threshold   = 3              # Require 3 successes
    unhealthy_threshold = 2              # Fail after 2 failures
  }
}
```

## Files

- `alb.tf` - ALB and target group resources
- `listener.tf` - HTTP and HTTPS listeners
- `variables.tf` - Input variables
- `outputs.tf` - Output values

## Architecture

```
Internet
    |
    | HTTP :80 / HTTPS :443
    v
[Application Load Balancer] (in public subnets)
    |
    | Routes to target group
    v
[Target Group] - Health checks on /health
    |
    | Forwards traffic to:
    +-- EC2 Instance 1 (Port 80, 8080)
    +-- EC2 Instance 2 (Port 80, 8080)
    +-- EC2 Instance 3 (Port 80, 8080)
```

## Listener Details

### HTTP Listener (Port 80)

**Always enabled**

```hcl
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.app_alb.arn
  port              = 80
  protocol          = "HTTP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app_tg.arn
  }
}
```

**Behavior:**
- Listens on port 80
- Forwards all requests to target group
- No SSL/TLS termination

### HTTPS Listener (Port 443)

**Only enabled if `certificate_arn` provided**

```hcl
resource "aws_lb_listener" "https" {
  count             = var.certificate_arn != null ? 1 : 0
  load_balancer_arn = aws_lb.app_alb.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-2016-08"
  certificate_arn   = var.certificate_arn
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app_tg.arn
  }
}
```

**Behavior:**
- Listens on port 443
- Terminates SSL/TLS connection
- Uses certificate from ACM
- Forwards decrypted traffic to target group

## Getting a Certificate

### Option 1: Request from AWS Certificate Manager (Free)

```powershell
aws acm request-certificate \
  --domain-name example.com \
  --subject-alternative-names "*.example.com" \
  --validation-method DNS \
  --region us-east-2
```

### Option 2: Import Existing Certificate

```powershell
aws acm import-certificate \
  --certificate fileb://Certificate.pem \
  --certificate-chain fileb://CertificateChain.pem \
  --private-key fileb://PrivateKey.pem \
  --region us-east-2
```

## Testing the ALB

### Get ALB DNS Name

```powershell
terraform output -raw lb_dns_name
# Output: app-alb-1234567890.us-east-2.elb.amazonaws.com
```

### Test HTTP

```powershell
# Test root endpoint
curl http://app-alb-1234567890.us-east-2.elb.amazonaws.com/

# Expected response: "Hello from Python REST API!"

# Test health endpoint
curl http://app-alb-1234567890.us-east-2.elb.amazonaws.com/health

# Expected response: "ok"
```

### Test HTTPS (if configured)

```powershell
curl https://app-alb-1234567890.us-east-2.elb.amazonaws.com/
```

### Check Target Health

```powershell
aws elbv2 describe-target-health \
  --target-group-arn <target-group-arn> \
  --region us-east-2
```

## Monitoring

### ALB Metrics

```powershell
# View ALB metrics in CloudWatch
aws cloudwatch get-metric-statistics \
  --namespace AWS/ApplicationELB \
  --metric-name TargetResponseTime \
  --dimensions Name=LoadBalancer,Value=app/app-alb/1234567890 \
  --start-time 2024-01-01T00:00:00Z \
  --end-time 2024-01-01T01:00:00Z \
  --period 300 \
  --statistics Average
```

**Key Metrics:**
- `RequestCount` - Total requests
- `TargetResponseTime` - Average response time
- `HTTPCode_Target_5XX_Count` - Server errors
- `UnHealthyHostCount` - Unhealthy targets
- `HealthyHostCount` - Healthy targets

## Troubleshooting

### ALB Shows "UnHealthy" Targets

**Check EC2 instance logs:**
```bash
systemctl status python-api.service
curl http://localhost:8080/health
```

**Check security groups:**
- ALB SG must allow port 80 from internet
- EC2 SG must allow port 80/8080 from ALB SG

**Check health check path:**
- Endpoint must be accessible on EC2
- Must return HTTP 200 by default

### Cannot Access ALB

**Verify ALB is active:**
```powershell
aws elbv2 describe-load-balancers \
  --region us-east-2 \
  --query 'LoadBalancers[?LoadBalancerName==`app-alb`]'
```

**Check public subnet routing:**
```powershell
aws ec2 describe-route-tables \
  --filters "Name=association.subnet-id,Values=subnet-xxxxx" \
  --region us-east-2
```

## Advanced Configuration

### Add Path-Based Routing

```hcl
resource "aws_lb_listener_rule" "api_rule" {
  listener_arn = aws_lb_listener.http.arn
  priority     = 100
  
  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app_tg.arn
  }
  
  condition {
    path_pattern {
      values = ["/api/*"]
    }
  }
}
```

### Add Host-Based Routing

```hcl
resource "aws_lb_listener_rule" "host_rule" {
  listener_arn = aws_lb_listener.http.arn
  priority     = 100
  
  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app_tg.arn
  }
  
  condition {
    host_header {
      values = ["api.example.com"]
    }
  }
}
```

## Cost Considerations

- **ALB:** ~$0.0225/hour (~$16/month)
- **Data Processing:** $0.006 per LCU/hour
- **New Connections:** $0.006 per 25 new connections/LCU/hour
- **Processed Bytes:** $0.006 per GB/LCU/hour

**Estimate:** $20-30/month for typical workloads
