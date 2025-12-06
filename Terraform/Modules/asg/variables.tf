variable "lt_name" {}
variable "ami_id" {}
variable "instance_type" {}
variable "instance_profile_name" {}
variable "ec2_sg_id" {}
variable "user_data" {}
variable "asg_name" {}
variable "private_subnets" { type = list(string) }
variable "min_size" {}
variable "max_size" {}
variable "desired_capacity" {}
variable "target_group_arn" {}
variable "asg_tags" { type = list(map(string)) }

