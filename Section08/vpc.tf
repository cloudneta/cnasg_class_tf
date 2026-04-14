####################################
# VPC and Networking Configuration #
####################################

# VPC 모듈: 퍼블릭 및 프라이빗 서브넷을 포함하는 VPC를 생성
module "fe-vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~>6.5"

  name = "FE-VPC"
  cidr = var.FEVpcBlock
  azs  = var.availability_zones

  enable_dns_support   = true
  enable_dns_hostnames = true

  public_subnets  = var.FEpublic_subnet_blocks
  private_subnets = var.FEprivate_subnet_blocks

  enable_nat_gateway = true

  map_public_ip_on_launch = true

  igw_tags = {
    "Name" = "cnasg-FE-IGW"
  }
}

module "be-vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~>5.7"

  name = "BE-VPC"
  cidr = var.BEVpcBlock
  azs  = var.availability_zones

  enable_dns_support   = true
  enable_dns_hostnames = true

  public_subnets  = var.BEpublic_subnet_blocks
  private_subnets = var.BEprivate_subnet_blocks

  enable_nat_gateway = false

  map_public_ip_on_launch = true

  igw_tags = {
    "Name" = "cnasg-BE-IGW"
  }
}

