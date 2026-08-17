################################################
# [시나리오 2] 오픈 보안그룹 - FSBP EC2.19      #
# 인바운드 SSH가 0.0.0.0/0 에 전체 개방          #
# 어떤 인스턴스에도 붙이지 않고 존재 자체로 탐지 대상 #
################################################

resource "aws_security_group" "cnasg_vuln_open_sg" {
  name        = "cnasg-vuln-open-sg"
  description = "VULNERABLE: SSH inbound open to 0.0.0.0/0"
  vpc_id      = aws_vpc.cnasg.id

  ingress {
    description = "VULNERABLE: SSH open to the world"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "cnasg-vuln-open-sg"
  }
}

##########################################################
# [시나리오 4용] IMDSv1 인스턴스에 붙일 정상 격리 보안그룹    #
# 인바운드 없음 - SG 자체는 문제 없게 하여                  #
# "IMDSv1 허용"이라는 단일 취약점만 깨끗하게 탐지되도록 분리   #
##########################################################

resource "aws_security_group" "cnasg_instance_sg" {
  name        = "cnasg-section20-instance-sg"
  description = "IMDSv1 demo instance - no inbound rules"
  vpc_id      = aws_vpc.cnasg.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "cnasg-section20-instance-sg"
  }
}
