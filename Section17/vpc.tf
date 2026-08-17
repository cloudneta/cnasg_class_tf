####################################
# VPC and Networking Configuration #
####################################

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~>6.5"

  name = "cnasg-VPC"
  cidr = var.VpcBlock
  azs  = var.availability_zones

  enable_dns_support   = true
  enable_dns_hostnames = true

  public_subnets  = var.public_subnet_blocks
  private_subnets = var.private_subnet_blocks

  enable_nat_gateway = false

  map_public_ip_on_launch = true

  igw_tags = {
    "Name" = "cnasg-IGW"
  }

  tags = {
    "Environment" = "cnasg-lab"
  }
}

################################
# Security Group Configuration #
################################

resource "aws_security_group" "cnasg_sec_group" {
  vpc_id = module.vpc.vpc_id

  name        = "cnasg-sec-group"
  description = "Security group for cnasg-lab Host"

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.SgIngressSshCidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "cnasg-HOST-SG"
  }
}