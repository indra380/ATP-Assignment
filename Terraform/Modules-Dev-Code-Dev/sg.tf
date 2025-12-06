module "sg" {
  source        = "../Modules/sg"
  vpc_id        = module.dev_vpc_1.vpc_id
  vpc_name      = "dev-vpc"
  environment   = "dev"
  service_ports = [80, 443]
}
