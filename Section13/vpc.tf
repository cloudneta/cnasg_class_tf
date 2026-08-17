####################################
# VPC and Networking Configuration #
####################################

# VPC 모듈: 퍼블릭 및 프라이빗 서브넷을 포함하는 VPC를 생성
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

module "attacker-vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~>6.5"

  name = "attacker-VPC"
  cidr = var.AttackerVpcBlock
  azs  = var.availability_zones

  enable_dns_support   = true
  enable_dns_hostnames = true

  public_subnets  = var.Attacker_public_subnet_blocks

  enable_nat_gateway = false

  map_public_ip_on_launch = true

  igw_tags = {
    "Name" = "cnasg-Attacker-IGW"
  }
}



################################
# Security Group Configuration #
################################

# 보안 그룹: EC2 인스턴스를 위한 보안 그룹을 생성
resource "aws_security_group" "cnasg_sec_group" {
  vpc_id = module.vpc.vpc_id

  name        = "cnasg-sec-group"
  description = "Security group for cnasg-lab Host"
  
  # 인바운드 TCP 22 포트 허용(SSH,HTTP)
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

resource "aws_security_group" "cn_portal_sec_group" {
  vpc_id = module.vpc.vpc_id

  name        = "cn-portal-sec-group"
  description = "Security group for cn portal"
  
  # 인바운드 TCP 22/18080 포트 허용(SSH, Flask App)
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.SgIngressSshCidr]
  }

  ingress {
    from_port       = 18080
    to_port         = 18080
    protocol        = "tcp"
    cidr_blocks = [var.SgIngressSshCidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "CN-PORTAL-SG"
  }
}

resource "aws_security_group" "rds_sec_group" {
  vpc_id      = module.vpc.vpc_id
  name        = "rds-sec-group"
  description = "Security group for RDS"

  ingress {
    description     = "All inbound"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "All outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "RDS-SG" }
}

resource "aws_security_group" "cnasg_attacker_sec_group" {
  vpc_id = module.attacker-vpc.vpc_id

  name        = "cnasg-attacker-sec-group"
  description = "Security group for cnasg-attacker-lab Host"
  
  # 인바운드 TCP 22 포트 허용(SSH,HTTP)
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
    Name = "cnasg-ATTACKER-SG"
  }
}