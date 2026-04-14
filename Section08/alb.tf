########################
# FE-VPC: Application Load Balancer
########################

# ALB 생성 (퍼블릭 서브넷)
resource "aws_lb" "fe_web_alb" {
  name               = "cnasg-fe-web-alb"
  load_balancer_type = "application"
  internal           = false

  security_groups = [aws_security_group.alb_sec_group.id]
  subnets         = module.fe-vpc.public_subnets

  enable_deletion_protection = false

  tags = {
    Name = "CNASG-FE-WEB-ALB"
  }
}

# Target Group (WEB1/WEB2로 전달)
resource "aws_lb_target_group" "fe_web_tg" {
  name        = "cnasg-fe-web-tg"
  port        = 80
  protocol    = "HTTP"
  vpc_id      = module.fe-vpc.vpc_id
  target_type = "instance"

  health_check {
    enabled             = true
    protocol            = "HTTP"
    port                = "traffic-port"
    path                = "/"
    matcher             = "200-399"
    interval            = 15
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = {
    Name = "CNASG-FE-WEB-TG"
  }
}

# WEB1 등록
resource "aws_lb_target_group_attachment" "web1_attach" {
  target_group_arn = aws_lb_target_group.fe_web_tg.arn
  target_id        = aws_instance.web1_host.id
  port             = 80
}

# WEB2 등록
resource "aws_lb_target_group_attachment" "web2_attach" {
  target_group_arn = aws_lb_target_group.fe_web_tg.arn
  target_id        = aws_instance.web2_host.id
  port             = 80
}

# Listener (80 → TargetGroup)
resource "aws_lb_listener" "fe_web_listener_http" {
  load_balancer_arn = aws_lb.fe_web_alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.fe_web_tg.arn
  }
}
