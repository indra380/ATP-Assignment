output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = module.alb.lb_dns_name
}

output "vpc_id" {
  description = "VPC ID"
  value       = module.dev_vpc_1.vpc_id
}

output "private_subnets" {
  description = "Private subnet IDs"
  value       = module.dev_vpc_1.private_subnets_id
}

output "public_subnets" {
  description = "Public subnet IDs"
  value       = module.dev_vpc_1.public_subnets_id
}

output "target_group_arn" {
  description = "Target Group ARN"
  value       = module.alb.target_group_arn
}
