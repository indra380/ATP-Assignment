resource "aws_launch_template" "app_lt" {
  name_prefix   = var.lt_name
  image_id      = var.ami_id
  instance_type = var.instance_type
  iam_instance_profile {
    name = var.instance_profile_name
  }
  vpc_security_group_ids = [var.ec2_sg_id]
  user_data              = base64encode(var.user_data)
}

resource "aws_autoscaling_group" "app_asg" {
  name                      = var.asg_name
  vpc_zone_identifier       = var.private_subnets
  launch_template {
    id      = aws_launch_template.app_lt.id
    version = "$Latest"
  }
  min_size                  = var.min_size
  max_size                  = var.max_size
  desired_capacity          = var.desired_capacity
  target_group_arns         = [var.target_group_arn]
  health_check_type         = "EC2"
  health_check_grace_period = 300
  dynamic "tag" {
    for_each = var.asg_tags
    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = true
    }
  }
}
