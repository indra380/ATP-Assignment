module "alb" {
  source            = "../Modules/elb-alb"
  alb_name          = "app-alb"
  tg_name           = "app-tg"
  vpc_id            = module.dev_vpc_1.vpc_id
  public_subnets    = module.dev_vpc_1.public_subnets_id
  alb_sg_id         = module.sg.alb_sg_id
  health_check_path = "/health"
  certificate_arn   = null
}
