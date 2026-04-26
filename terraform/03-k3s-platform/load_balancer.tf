resource "aws_lb" "public" {
  name               = substr("${local.name_prefix}-alb", 0, 32)
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.sg_alb.id]
  subnets            = [data.terraform_remote_state.network.outputs.public_subnet_a_id, data.terraform_remote_state.network.outputs.public_subnet_b_id]

  tags = merge(local.common_tags, {
    Name      = "${local.name_prefix}-alb"
    Component = "alb"
  })
}

resource "aws_lb_target_group" "k3s_nodeport_http" {
  name        = substr("${local.name_prefix}-tg-30080", 0, 32)
  port        = 30080
  protocol    = "HTTP"
  target_type = "instance"
  vpc_id      = data.terraform_remote_state.network.outputs.vpc_id

  health_check {
    enabled             = true
    protocol            = "HTTP"
    port                = "30080"
    path                = "/"
    matcher             = "200-399"
    interval            = 30
    timeout             = 6
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  tags = merge(local.common_tags, {
    Name      = "${local.name_prefix}-tg-30080"
    Component = "alb"
  })
}

resource "aws_lb_target_group_attachment" "k3s_server" {
  target_group_arn = aws_lb_target_group.k3s_nodeport_http.arn
  target_id        = aws_instance.k3s_server.id
  port             = 30080
}

resource "aws_lb_target_group_attachment" "k3s_worker" {
  target_group_arn = aws_lb_target_group.k3s_nodeport_http.arn
  target_id        = aws_instance.k3s_worker.id
  port             = 30080
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.public.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.k3s_nodeport_http.arn
  }
}
