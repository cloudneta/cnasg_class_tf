################################
# Security Group Configuration #
################################

########################
# FE-VPC: Bastion SG
########################
resource "aws_security_group" "bastion_sec_group" {
  vpc_id      = module.fe-vpc.vpc_id
  name        = "bastion-sec-group"
  description = "Security group for Bastion Host"

  ingress {
    description = "SSH from my IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.SgIngressSshCidr]
  }

  egress {
    description = "All outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "BASTION-HOST-SG" }
}

########################
# FE-VPC: Public ALB SG
########################
resource "aws_security_group" "alb_sec_group" {
  vpc_id      = module.fe-vpc.vpc_id
  name        = "alb-sec-group"
  description = "Security group for Public ALB"

  ingress {
    description = "HTTP from Internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "All outbound (ALB to Targets)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "ALB-SG" }
}

########################
# FE-VPC: WEB1 SG
########################
resource "aws_security_group" "web1_sec_group" {
  vpc_id      = module.fe-vpc.vpc_id
  name        = "web1-sec-group"
  description = "Security group for WEB1"

  ingress {
    description     = "SSH from Bastion"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    cidr_blocks = [var.FEVpcBlock]
  }

  egress {
    description = "All outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "WEB1-HOST-SG" }
}

########################
# FE-VPC: WEB2 SG
########################
resource "aws_security_group" "web2_sec_group" {
  vpc_id      = module.fe-vpc.vpc_id
  name        = "web2-sec-group"
  description = "Security group for WEB2"

  ingress {
    description     = "SSH from Bastion"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    cidr_blocks = [var.FEVpcBlock]
  }

  egress {
    description = "All outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "WEB2-HOST-SG" }
}

########################
# BE-VPC: DB_API SG
########################
resource "aws_security_group" "db_api_sec_group" {
  vpc_id      = module.be-vpc.vpc_id
  name        = "db-api-sec-group"
  description = "Security group for DB_API EC2"

  ingress {
    description = "HTTP from All"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH (optional)"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.SgIngressSshCidr]
  }

  egress {
    description = "All outbound (DB connect etc.)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "DB-API-SG" }
}

########################
# BE-VPC: RDS SG
########################
resource "aws_security_group" "rds_sec_group" {
  vpc_id      = module.be-vpc.vpc_id
  name        = "rds-sec-group"
  description = "Security group for RDS"

  ingress {
    description     = "MySQL from DB_API SG"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.db_api_sec_group.id]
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

