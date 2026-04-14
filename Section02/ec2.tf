########################
# Provider Definitions #
########################

# AWS 공급자: 지정된 리전에서 AWS 리소스를 설정
provider "aws" {
  region = var.TargetRegion
}



######################
# EC2 Instance Setup #
######################

# 최신 AL2023 AMI ID를 AWS SSM Parameter Store에서 가져옴.
data "aws_ssm_parameter" "ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}


# EC2 인스턴스를 생성.
resource "aws_instance" "eks_bastion" {
  ami                         = data.aws_ssm_parameter.ami.value
  instance_type               = var.MyInstanceType
  key_name                    = var.KeyName
  subnet_id                   = module.vpc.public_subnets[0]
  associate_public_ip_address = true
  private_ip                  = "192.168.1.100"
  vpc_security_group_ids      = [aws_security_group.cnasg_sec_group.id]

  tags = {
    Name = "cnaee-bastion-EC2"
  }

  user_data = <<-EOF
    #!/bin/bash

    echo 'export AWS_PAGER=""' >> /etc/profile
    echo "export AWS_DEFAULT_REGION=${var.TargetRegion}" >> /etc/profile

    # IAM User Credentials
    aws configure set aws_access_key_id ${var.MyIamUserAccessKeyID}
    aws configure set aws_secret_access_key ${var.MyIamUserSecretAccessKey}
    aws configure set default.region ${var.TargetRegion}
    export ACCOUNT_ID=$(aws sts get-caller-identity --query 'Account' --output text)
    echo "export ACCOUNT_ID=$(aws sts get-caller-identity --query 'Account' --output text)" >> /etc/profile

    wget https://busybox.net/downloads/binaries/1.31.0-defconfig-multiarch-musl/busybox-x86_64
    mv busybox-x86_64 busybox
    chmod +x busybox
    echo "<h1>CNASG Web Server</h1>" > index.html
    nohup ./busybox httpd -f -p 80 &
    EOF
  
  user_data_replace_on_change = true
  
}