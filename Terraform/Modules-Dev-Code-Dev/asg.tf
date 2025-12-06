module "asg" {
  source                = "../Modules/asg"
  lt_name               = "app-lt"
  ami_id                = "ami-0f5fcdfbd140e4ab7"
  instance_type         = "t3.micro"
  instance_profile_name = module.iam.instance_profile_name
  ec2_sg_id             = module.sg.ec2_sg_id
  user_data             = file("../Scripts/User_data.sh")
  asg_name              = "app-asg"
  private_subnets       = module.dev_vpc_1.private_subnets_id
  min_size              = 2
  max_size              = 5
  desired_capacity      = 2
  target_group_arn      = module.alb.target_group_arn
  asg_tags              = []
}