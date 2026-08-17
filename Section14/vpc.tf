####################################
# VPC and Networking Configuration #
####################################

# VPC 모듈: 퍼블릭(Teleport Proxy) 및 프라이빗(Frontend/Backend) 서브넷을 포함하는 VPC를 생성
# NOTE: Private 서브넷의 노드들이 패키지 설치(dnf, docker 등)를 위해 아웃바운드 인터넷이 필요하므로 NAT Gateway를 활성화한다.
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

  enable_nat_gateway = true
  single_nat_gateway = true

  map_public_ip_on_launch = true

  igw_tags = {
    "Name" = "cnasg-IGW"
  }

  nat_gateway_tags = {
    "Name" = "cnasg-NATGW"
  }

  tags = {
    "Environment" = "cnasg-lab"
  }
}

################################
# Security Group Configuration #
################################

# LAB-ADMIN(Teleport Auth/Proxy) 보안 그룹
# - 22: SSH 접속용
# - 443: Teleport Proxy Web UI / tsh 클라이언트 접근용 (nip.io + ACME HTTPS)
# - 3080: Teleport Proxy 기본 포트 (443과 별도로 열어두되, 실습 중 web_listen_addr 443 통일 예정)
# - 3025: Teleport Auth Service - Frontend/Backend 노드들이 이 서브넷 CIDR 내부에서 접근
# - 3024: Teleport Reverse Tunnel(Agent가 Proxy로 접속) - Private 노드들의 Outbound가 Public IGW를 통해 나가므로 CIDR 전체 허용
resource "aws_security_group" "lab_admin_sec_group" {
  vpc_id = module.vpc.vpc_id

  name        = "lab-admin-sec-group"
  description = "Security group for LAB-ADMIN (Teleport Auth/Proxy)"

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.SgIngressSshCidr]
  }

  ingress {
    description = "ACME HTTP-01 challenge)"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Teleport Proxy Web UI / tsh (HTTPS, nip.io + ACME)"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Teleport Reverse Tunnel from Agents (Full VPC CIDR)"
    from_port   = 3024
    to_port     = 3025
    protocol    = "tcp"
    cidr_blocks = [var.VpcBlock]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "LAB-ADMIN-SG"
  }
}

# Frontend/Backend 노드 공통 보안 그룹
# - 22: root 계정 + 고정 패스워드(cnasg1234!) SSH 접근 허용 (배스천 경유 없이 LAB-ADMIN에서 바로 패스워드 로그인)
#        VPC 내부 대역만 허용 - Private 노드는 Public IP가 없어 실질적으로 LAB-ADMIN 경유로만 접근 가능
resource "aws_security_group" "node_sec_group" {
  vpc_id = module.vpc.vpc_id

  name        = "cnasg-node-sec-group"
  description = "Security group for Frontend/Backend nodes (SSH-key based, pre-Teleport)"

  ingress {
    description = "SSH (VPC internal CIDR only - private nodes have no public IP)"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.VpcBlock]
  }

  ingress {
    description = "k3s Kubernetes API server (agent to server)"
    from_port   = 6443
    to_port     = 6443
    protocol    = "tcp"
    cidr_blocks = [var.VpcBlock]
  }

  ingress {
    description = "k3s Flannel VXLAN (pod networking between nodes)"
    from_port   = 8472
    to_port     = 8472
    protocol    = "udp"
    cidr_blocks = [var.VpcBlock]
  }

  ingress {
    description = "k3s kubelet metrics API"
    from_port   = 10250
    to_port     = 10250
    protocol    = "tcp"
    cidr_blocks = [var.VpcBlock]
  }

  ingress {
    description = "Teleport SSH Service (direct dial from Proxy)"
    from_port   = 3022
    to_port     = 3022
    protocol    = "tcp"
    cidr_blocks = [var.VpcBlock]
  }

  ingress {
    description = "k3s NodePort range (for app/service exposure - e.g. lynx test from LAB-ADMIN)"
    from_port   = 30000
    to_port     = 32767
    protocol    = "tcp"
    cidr_blocks = [var.VpcBlock]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "CNASG-NODE-SG"
  }
}
