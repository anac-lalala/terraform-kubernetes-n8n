resource "aws_instance" "k3s_server" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type_k3s_server
  subnet_id                   = data.terraform_remote_state.network.outputs.public_subnet_a_id
  vpc_security_group_ids      = [aws_security_group.sg_k3s_nodes.id]
  key_name                    = var.key_name
  associate_public_ip_address = true
  user_data                   = file("${path.module}/scripts/install-k3s-server.sh")

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_size
    delete_on_termination = true
  }

  tags = merge(local.common_tags, {
    Name      = "${local.name_prefix}-k3s-server"
    Component = "k3s-server"
    Role      = "control-plane-and-worker"
  })
}

resource "aws_instance" "k3s_worker" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type_k3s_worker
  subnet_id                   = data.terraform_remote_state.network.outputs.public_subnet_b_id
  vpc_security_group_ids      = [aws_security_group.sg_k3s_nodes.id]
  key_name                    = var.key_name
  associate_public_ip_address = true
  user_data                   = file("${path.module}/scripts/install-k3s-worker.sh")

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_size
    delete_on_termination = true
  }

  tags = merge(local.common_tags, {
    Name      = "${local.name_prefix}-k3s-worker"
    Component = "k3s-worker"
    Role      = "worker"
  })
}
