# PundIt deployment: FastAPI on EC2 with an elastic IP and PostgreSQL on RDS
# The database and elastic IP are created in the AWS console so they survive redeployment

terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.region
}

# Latest Ubuntu 26.04 LTS image from Canonical
data "aws_ssm_parameter" "ubuntu_ami" {
  name = "/aws/service/canonical/ubuntu/server/26.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

# Only allow SSH from EC2 Instance Connect
data "aws_ip_ranges" "ec2_instance_connect" {
  services = ["EC2_INSTANCE_CONNECT"]
  regions = [var.region]
}

# RDS database created in the console (database-1)
data "aws_db_instance" "database" {
  db_instance_identifier = var.db_identifier
}

# Elastic IP created in the console (tagged name = my_eip)
# The tag name is lowercase as AWS tags are case sensitive
data "aws_eip" "my_eip" {
  filter {
    name = "tag:name"
    values = [var.eip_name]
  }
}

resource "aws_security_group" "server" {
  name = "${var.instance_name}-sg"
  description = "PundIt API server"

  ingress {
    description = "PundIt API"
    from_port = var.app_port
    to_port = var.app_port
    protocol = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH from EC2 Instance Connect only"
    from_port = 22
    to_port = 22
    protocol = "tcp"
    cidr_blocks = data.aws_ip_ranges.ec2_instance_connect.cidr_blocks
  }

  egress {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Allow the API server to connect to PostgreSQL on port 5432
resource "aws_vpc_security_group_ingress_rule" "db_from_server" {
  security_group_id = tolist(data.aws_db_instance.database.vpc_security_groups)[0]
  referenced_security_group_id = aws_security_group.server.id
  from_port = 5432
  to_port = 5432
  ip_protocol = "tcp"
  description = "PundIt API server"
}

resource "aws_instance" "server" {
  ami = data.aws_ssm_parameter.ubuntu_ami.value
  instance_type = var.instance_type
  vpc_security_group_ids = [aws_security_group.server.id]
  user_data_replace_on_change = true

  # Runs once when the server is created to clone and start the backend
  # Database password and admin key are passed in through GitHub secrets
  user_data = templatefile("${path.module}/user_data.tpl", {
    repo_url = var.backend_repo_url
    app_port = var.app_port
    db_user = data.aws_db_instance.database.master_username
    db_pwd = urlencode(var.db_pwd)
    db_host = data.aws_db_instance.database.address
    db_port = data.aws_db_instance.database.port
    db_name = var.db_name
    admin_key = var.admin_key
  })

  tags = {
    Name = var.instance_name
  }
}

resource "aws_eip_association" "server" {
  instance_id = aws_instance.server.id
  allocation_id = data.aws_eip.my_eip.id
}

output "public_url" {
  description = "API address (add /docs for Swagger)"
  value = "http://${data.aws_eip.my_eip.public_ip}:${var.app_port}/"
}