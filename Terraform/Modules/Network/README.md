# Network Module

This module creates a complete VPC infrastructure with public and private subnets across multiple availability zones.

## Overview

The Network module provides:
- VPC with configurable CIDR block
- Public subnets for resources that need internet access
- Private subnets for secure resources
- Internet Gateway for public subnet routing
- Route tables and routes for both public and private subnets
- Support for NAT Gateway in private subnets

## Variables

| Name | Type | Required | Default | Description |
|------|------|----------|---------|-------------|
| `vpc_cidr` | string | Yes | - | CIDR block for VPC |
| `vpc_name` | string | Yes | - | Name of the VPC |
| `environment` | string | Yes | - | Environment tag (e.g., Production, Dev) |
| `public_cidr_block` | list(string) | Yes | - | CIDR blocks for public subnets |
| `private_cidr_block` | list(string) | Yes | - | CIDR blocks for private subnets |
| `azs` | list(string) | Yes | - | Availability zones for subnets |
| `owner` | string | No | "DevOps Team" | Owner tag for resources |

## Outputs

| Name | Description |
|------|-------------|
| `vpc_id` | VPC ID |
| `vpc_name` | VPC name |
| `environment` | Environment tag |
| `public_subnets_id` | List of public subnet IDs |
| `private_subnets_id` | List of private subnet IDs |
| `public_subnets_id_1` | List of public subnet IDs (alternate) |
| `private_subnets_id_1` | List of private subnet IDs (alternate) |
| `private_route_table_id` | Private route table ID |

## Example Usage

```hcl
module "network" {
  source             = "./Modules/Network"
  vpc_cidr           = "10.90.0.0/16"
  vpc_name           = "dev-vpc"
  environment        = "Development"
  public_cidr_block  = ["10.90.1.0/24", "10.90.2.0/24"]
  private_cidr_block = ["10.90.10.0/24", "10.90.20.0/24"]
  azs                = ["us-east-2a", "us-east-2b"]
  owner              = "DevOps-Team"
}
```

## Network Design

```
VPC: 10.90.0.0/16
├── Public Subnets (Internet-facing)
│   ├── 10.90.1.0/24 (us-east-2a)
│   └── 10.90.2.0/24 (us-east-2b)
├── Private Subnets (Internal)
│   ├── 10.90.10.0/24 (us-east-2a)
│   └── 10.90.20.0/24 (us-east-2b)
└── Internet Gateway (IGW)
```

## Routing

### Public Route Table
- Destination: `0.0.0.0/0` → Internet Gateway
- Associated with: Public subnets

### Private Route Table
- Destination: `0.0.0.0/0` → NAT Gateway (if configured)
- Associated with: Private subnets

## Files

- `vpc.tf` - VPC resource
- `public_subnets.tf` - Public subnet creation
- `private_subnets.tf` - Private subnet creation
- `routing.tf` - Route table and route configuration
- `locals.tf` - Local variables
- `variables.tf` - Input variables
- `outputs.tf` - Output values

## Best Practices

1. **Subnet Distribution:** Distribute subnets across multiple AZs for high availability
2. **CIDR Planning:** Ensure subnets don't overlap
3. **Tagging:** All resources are tagged with VPC name and environment
4. **DNS:** Enable DNS hostnames and DNS support for VPC
5. **Flow Logs:** Consider enabling VPC Flow Logs for monitoring

## Scaling Considerations

- Maximum subnets per VPC: /16 can support up to 256 /24 subnets
- Plan for future growth when selecting CIDR block
- Use smaller subnets (/25, /26) for more granular control

## Security Notes

- Private subnets have no direct internet access
- Use NAT Gateway for outbound internet access from private subnets
- Network ACLs allow all traffic by default
- Restrict traffic with security groups (see sg module)
