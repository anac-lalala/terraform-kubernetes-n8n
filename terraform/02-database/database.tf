resource "aws_security_group" "sg_database" {
  name        = "${local.name_prefix}-sg-database"
  description = "Security group for PostgreSQL EC2"
  vpc_id      = data.terraform_remote_state.network.outputs.vpc_id

  tags = merge(local.common_tags, {
    Name      = "${local.name_prefix}-sg-database"
    Component = "database"
  })
}

resource "aws_vpc_security_group_ingress_rule" "db_ssh_in" {
  security_group_id = aws_security_group.sg_database.id
  description       = "SSH admin access"
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
  cidr_ipv4         = var.allowed_ssh_cidr
}

resource "aws_vpc_security_group_ingress_rule" "db_postgres_from_k3s" {
  security_group_id = aws_security_group.sg_database.id
  description       = "PostgreSQL from VPC internal CIDR"
  from_port         = 5432
  to_port           = 5432
  ip_protocol       = "tcp"
  cidr_ipv4         = data.terraform_remote_state.network.outputs.vpc_cidr
}

resource "aws_vpc_security_group_egress_rule" "db_egress_all" {
  security_group_id = aws_security_group.sg_database.id
  description       = "Outbound access"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_ebs_volume" "db_data" {
  availability_zone = data.terraform_remote_state.network.outputs.availability_zones[0]
  size              = var.db_volume_size
  type              = "gp3"

  tags = merge(local.common_tags, {
    Name      = "${local.name_prefix}-postgres-data"
    Component = "database"
  })
}

resource "aws_instance" "database" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type_db
  subnet_id                   = data.terraform_remote_state.network.outputs.db_subnet_a_id
  vpc_security_group_ids      = [aws_security_group.sg_database.id]
  key_name                    = var.key_name
  associate_public_ip_address = true
  user_data = templatefile("${path.module}/scripts/install-postgres.sh.tftpl", {
    vpc_cidr      = data.terraform_remote_state.network.outputs.vpc_cidr
    n8n_db_name   = var.n8n_db_name
    n8n_db_user   = var.n8n_db_user
    n8n_db_password = var.n8n_db_password
  })

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_size
    delete_on_termination = true
  }

  tags = merge(local.common_tags, {
    Name      = "${local.name_prefix}-postgres"
    Component = "database"
    Role      = "postgresql"
  })
}

resource "aws_volume_attachment" "db_data" {
  device_name = "/dev/sdf"
  volume_id   = aws_ebs_volume.db_data.id
  instance_id = aws_instance.database.id
}
