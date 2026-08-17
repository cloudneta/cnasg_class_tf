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
resource "aws_instance" "lab_admin" {
  ami                         = data.aws_ssm_parameter.ami.value
  instance_type               = var.MyInstanceType
  key_name                    = var.KeyName
  subnet_id                   = module.vpc.public_subnets[0]
  associate_public_ip_address = true
  private_ip                  = "192.168.1.100"
  vpc_security_group_ids      = [aws_security_group.cnasg_sec_group.id]

  tags = {
    Name = "LAB-ADMIN"
  }

  user_data = <<-EOF
    #!/bin/bash
    hostnamectl --static set-hostname LAB-ADMIN

    # Convenience
    echo 'alias vi=vim' >> /etc/profile
    echo "sudo su -" >> /home/ec2-user/.bashrc

    # Change Timezone
    sed -i "s/UTC/Asia\/Seoul/g" /etc/sysconfig/clock
    ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime

    # Install Packages
    dnf install -y httpd php tree git htop jq mariadb105
    wget https://github.com/mikefarah/yq/releases/latest/download/yq_linux_amd64 -O /usr/local/bin/yq
    chmod +x /usr/local/bin/yq

    echo 'export AWS_PAGER=""' >> /etc/profile
    echo "export AWS_DEFAULT_REGION=${var.TargetRegion}" >> /etc/profile

    # IAM User Credentials
    aws configure set aws_access_key_id ${var.MyIamUserAccessKeyID}
    aws configure set aws_secret_access_key ${var.MyIamUserSecretAccessKey}
    aws configure set default.region ${var.TargetRegion}
    export NICKNAME=${var.NickName}
    echo "export NICKNAME=${var.NickName}" >> /etc/profile
    export ACCOUNT_ID=$(aws sts get-caller-identity --query 'Account' --output text)
    echo "export ACCOUNT_ID=$(aws sts get-caller-identity --query 'Account' --output text)" >> /etc/profile

    # Test Python File
    curl -o /root/gen-membership-csv.py https://raw.githubusercontent.com/cloudneta/ongja/refs/heads/main/gen-membership-csv.py
    EOF
  
  user_data_replace_on_change = true
  
}

resource "aws_instance" "cn_portal" {
  ami                         = data.aws_ssm_parameter.ami.value
  instance_type               = var.MyInstanceType
  key_name                    = var.KeyName
  subnet_id                   = module.vpc.public_subnets[1]
  associate_public_ip_address = true
  private_ip                  = "192.168.2.100"
  vpc_security_group_ids      = [aws_security_group.cn_portal_sec_group.id]

  tags = {
    Name = "CN-PORTAL"
  }

  user_data = <<-EOF
    #!/bin/bash
    hostnamectl --static set-hostname CN-PORTAL

    # Convenience
    echo 'alias vi=vim' >> /etc/profile
    echo "sudo su -" >> /home/ec2-user/.bashrc

    # Change Timezone
    sed -i "s/UTC/Asia\/Seoul/g" /etc/sysconfig/clock
    ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime

    # Install Packages
    dnf install -y httpd php tree git htop jq python3-pip mariadb105
    wget https://github.com/mikefarah/yq/releases/latest/download/yq_linux_amd64 -O /usr/local/bin/yq
    chmod +x /usr/local/bin/yq

    # Web Application
    pip3 install flask boto3 pymysql python-dotenv
    git clone https://github.com/cloudneta/cn-portal.git /root/cn-portal
    EOF
  
  user_data_replace_on_change = true
  
}

resource "aws_instance" "lab_attacker" {
  ami                         = data.aws_ssm_parameter.ami.value
  instance_type               = var.MyInstanceType
  key_name                    = var.KeyName
  subnet_id                   = module.attacker-vpc.public_subnets[0]
  associate_public_ip_address = true
  private_ip                  = "10.10.1.100"
  vpc_security_group_ids      = [aws_security_group.cnasg_attacker_sec_group.id]

  tags = {
    Name = "LAB-ATTACKER"
  }

  user_data = <<-EOF
    #!/bin/bash
    hostnamectl --static set-hostname LAB-ATTACKER

    # Convenience
    echo 'alias vi=vim' >> /etc/profile
    echo "sudo su -" >> /home/ec2-user/.bashrc

    # Change Timezone
    sed -i "s/UTC/Asia\/Seoul/g" /etc/sysconfig/clock
    ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime

    # Install Packages
    dnf install -y httpd php tree git htop jq mariadb105
    wget https://github.com/mikefarah/yq/releases/latest/download/yq_linux_amd64 -O /usr/local/bin/yq
    chmod +x /usr/local/bin/yq

    EOF
  
  user_data_replace_on_change = true
  
}