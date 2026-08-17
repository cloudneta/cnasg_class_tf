######################################################
# [시나리오 4] IMDSv1 허용 인스턴스 - FSBP EC2.8       #
# http_tokens = "optional" 이면 IMDSv1(토큰 없는 요청)도 #
# 계속 허용됨 - SSRF로 임시 자격증명 탈취 가능 (섹션 17 콜백) #
######################################################

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.TargetRegion

  default_tags {
    tags = {
      cnasg-section = "20"
      cnasg-owner   = var.NickName
    }
  }
}

data "aws_ssm_parameter" "ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_instance" "cnasg_vuln_imdsv1" {
  ami                         = data.aws_ssm_parameter.ami.value
  instance_type               = var.MyInstanceType
  subnet_id                   = aws_subnet.public.id
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.cnasg_instance_sg.id]

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "optional" # VULNERABLE: "required"이어야 IMDSv2 강제
  }

  tags = {
    Name = "cnasg-vuln-imdsv1-instance"
  }
}
