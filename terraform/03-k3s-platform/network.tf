resource "aws_security_group" "sg_alb" {
  name        = "${local.name_prefix}-sg-alb"
  description = "Security group for public ALB"
  vpc_id      = data.terraform_remote_state.network.outputs.vpc_id

  tags = merge(local.common_tags, {
    Name      = "${local.name_prefix}-sg-alb"
    Component = "alb"
  })
}

resource "aws_vpc_security_group_ingress_rule" "alb_http_in" {
  security_group_id = aws_security_group.sg_alb.id
  description       = "HTTP from internet"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_security_group" "sg_k3s_nodes" {
  name        = "${local.name_prefix}-sg-k3s-nodes"
  description = "Security group for K3s server and worker nodes"
  vpc_id      = data.terraform_remote_state.network.outputs.vpc_id

  tags = merge(local.common_tags, {
    Name      = "${local.name_prefix}-sg-k3s-nodes"
    Component = "k3s"
  })
}

resource "aws_vpc_security_group_ingress_rule" "k3s_ssh_in" {
  security_group_id = aws_security_group.sg_k3s_nodes.id
  description       = "SSH admin access"
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
  cidr_ipv4         = var.allowed_ssh_cidr
}

resource "aws_vpc_security_group_ingress_rule" "k3s_api_in" {
  security_group_id = aws_security_group.sg_k3s_nodes.id
  description       = "Kubernetes API for admin access"
  from_port         = 6443
  to_port           = 6443
  ip_protocol       = "tcp"
  cidr_ipv4         = var.allowed_ssh_cidr
}

resource "aws_vpc_security_group_ingress_rule" "k3s_http_from_alb" {
  security_group_id            = aws_security_group.sg_k3s_nodes.id
  description                  = "NodePort HTTP from ALB"
  from_port                    = 30080
  to_port                      = 30080
  ip_protocol                  = "tcp"
  referenced_security_group_id = aws_security_group.sg_alb.id
}

resource "aws_vpc_security_group_ingress_rule" "k3s_https_from_alb" {
  security_group_id            = aws_security_group.sg_k3s_nodes.id
  description                  = "NodePort HTTPS from ALB"
  from_port                    = 30443
  to_port                      = 30443
  ip_protocol                  = "tcp"
  referenced_security_group_id = aws_security_group.sg_alb.id
}

resource "aws_vpc_security_group_ingress_rule" "k3s_internal_all" {
  security_group_id            = aws_security_group.sg_k3s_nodes.id
  description                  = "Internal node-to-node traffic"
  ip_protocol                  = "-1"
  referenced_security_group_id = aws_security_group.sg_k3s_nodes.id
}

resource "aws_vpc_security_group_egress_rule" "alb_to_k3s_nodeports" {
  security_group_id            = aws_security_group.sg_alb.id
  description                  = "Forward traffic from ALB to K3s node ports"
  from_port                    = 30080
  to_port                      = 30443
  ip_protocol                  = "tcp"
  referenced_security_group_id = aws_security_group.sg_k3s_nodes.id
}

resource "aws_vpc_security_group_egress_rule" "alb_egress_all" {
  security_group_id = aws_security_group.sg_alb.id
  description       = "Outbound access"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "k3s_egress_all" {
  security_group_id = aws_security_group.sg_k3s_nodes.id
  description       = "Outbound access"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}
