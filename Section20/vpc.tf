####################################
# VPC and Networking Configuration #
####################################

# 관리용 인스턴스가 없고, IMDSv1 취약 인스턴스 1대만 배치하면 되므로
# 이전(섹션 17 등)처럼 3-AZ 퍼블릭/프라이빗 모듈 구성 대신
# 최소 구성(퍼블릭 서브넷 1개, NAT 없음)으로 단순화.

resource "aws_vpc" "cnasg" {
  cidr_block           = var.VpcBlock
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "cnasg-section20-VPC"
  }
}

resource "aws_internet_gateway" "cnasg" {
  vpc_id = aws_vpc.cnasg.id

  tags = {
    Name = "cnasg-section20-IGW"
  }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.cnasg.id
  cidr_block               = var.PublicSubnetBlock
  availability_zone        = var.AvailabilityZone
  map_public_ip_on_launch  = true

  tags = {
    Name = "cnasg-section20-public-subnet"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.cnasg.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.cnasg.id
  }

  tags = {
    Name = "cnasg-section20-public-rt"
  }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}
