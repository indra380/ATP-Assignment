variable "alb_name" {}
variable "tg_name" {}
variable "vpc_id" {}
variable "public_subnets" { type = list(string) }
variable "alb_sg_id" {}
variable "health_check_path" { default = "/health" }
variable "certificate_arn" {
  type    = string
  default = null
}