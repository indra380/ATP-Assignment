# Security Groups Module

This module creates and manages AWS Security Groups for ALB and EC2 instances with proper inbound/outbound rules.

## Overview

The Security Groups module provides three security groups:
- **ALB SG**: Accepts HTTP/HTTPS traffic from the internet
- **EC2 SG**: Only accepts traffic from ALB SG (private access)
- **Allow All SG**: Legacy SG with dynamic port management

## Variables

| Name | Type | Required | Default | Description |
|------|------|----------|---------|-------------|
| `vpc_id` | string | Yes | - | VPC ID for security groups |
| `vpc_name` | string | Yes | - | VPC name (used in SG names) |
| `environment` | string | Yes | - | Environment tag (e.g., Production) |
| `service_ports` | list(string) | No | [] | Ports to allow in allow_all SG |

## Outputs

| Name | Description |
|------|-------------|
| `sg_id` | Allow All SG ID |
| `alb_sg_id` | ALB Security Group ID |
| `ec2_sg_id` | EC2 Security Group ID |
| `ec2_sg_name` | EC2 Security Group name |

## Example Usage

```hcl
module "sg" {
  source      = "./Modules/sg"
  vpc_id      = module.network.vpc_id
  vpc_name    = module.network.vpc_name
  environment = "Production"
  service_ports = ["80", "443", "8080", "22"]
}
```

## Security Group Details

### ALB Security Group (`alb_sg`)
**Purpose:** Allows inbound traffic from the internet to the load balancer

**Ingress Rules:**
- Port 80 (HTTP) from 0.0.0.0/0
- Port 443 (HTTPS) from 0.0.0.0/0

**Egress Rules:**
- All traffic (0.0.0.0/0)

**Use Case:** ALB listens on HTTP/HTTPS and forwards to EC2 instances

### EC2 Security Group (`ec2_sg`)
**Purpose:** Only allows traffic from the ALB security group

**Ingress Rules:**
- Port 80 (HTTP) from ALB SG only
- Port 8080 (Python API) from ALB SG only

**Egress Rules:**
- All traffic (0.0.0.0/0)

**Use Case:** EC2 instances are isolated; only ALB can communicate with them

### Allow All Security Group (`allow_all`)
**Purpose:** Legacy SG with dynamic port management

**Ingress Rules:**
- Dynamic rules based on `service_ports` variable from 0.0.0.0/0

**Egress Rules:**
- Dynamic rules based on local `ports_out` variable

**Use Case:** General-purpose SG for testing or legacy applications

## Network Flow Diagram

```
Internet (0.0.0.0/0)
    |
    | :80, :443
    v
[ALB SG]
    |
    | Forward to target group
    v
[EC2 SG] - Only allows traffic from ALB SG
    |
    | :80, :8080
    v
[EC2 Instances]
    |
    v
[Python REST API]
```

## Files

- `sg.tf` - Security group resources
- `locals.tf` - Local variables for port configuration
- `variables.tf` - Input variables
- `outputs.tf` - Output values

## Best Practices

1. **Principle of Least Privilege**: EC2 only accepts traffic from ALB, not from internet
2. **Protocol Specificity**: Use exact protocols (TCP/UDP) instead of -1 (all)
3. **Port Restrictions**: Only open required ports
4. **Source Restrictions**: Restrict to source security groups or CIDR ranges
5. **Tagging**: All SGs are tagged with environment and VPC name

## Modifying Rules

### Add SSH Access to EC2 SG

```hcl
resource "aws_security_group_rule" "ec2_ssh" {
  type              = "ingress"
  from_port         = 22
  to_port           = 22
  protocol          = "tcp"
  cidr_blocks       = ["YOUR_IP/32"]  # Your IP address
  security_group_id = aws_security_group.ec2_sg.id
}
```

### Add Custom Port to EC2 SG

```hcl
resource "aws_security_group_rule" "ec2_custom" {
  type                     = "ingress"
  from_port                = 3306
  to_port                  = 3306
  protocol                 = "tcp"
  source_security_group_id = aws_security_group.alb_sg.id
  security_group_id        = aws_security_group.ec2_sg.id
}
```

## Troubleshooting

### ALB Cannot Connect to EC2
1. Verify ALB SG ID matches source in EC2 SG ingress rule
2. Check EC2 instance security group is attached correctly
3. Verify instance is running and listening on port 80/8080

### Port Conflicts
If port is in use on EC2:
```bash
netstat -tuln | grep LISTEN
ss -tuln | grep :8080
```

## Security Considerations

- ✅ EC2 instances not exposed to internet
- ✅ Traffic flows through ALB only
- ✅ ALB visible to internet (intentional)
- ✅ All egress allowed from EC2 (for updates, API calls)
- ⚠️ Consider restricting egress if security is critical

## Compliance

- SOC 2: Follows principle of least privilege
- PCI DSS: Can restrict to specific CIDR blocks
- HIPAA: Supports VPC isolation and encryption in transit
