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

  metadata_options {
    http_tokens               = "optional"   # optional = IMDSv1 허용 (토큰 없어도 접근 가능)
    http_endpoint             = "enabled"    # IMDS 엔드포인트 활성화
    http_put_response_hop_limit = 2          # 필요시 조절 (SSRF 우회 관련)
  }

  tags = {
    Name = "LAB-ADMIN"
  }

  user_data = <<-EOF
    #!/bin/bash
    hostnamectl --static set-hostname LAB-ADMIN

    # Change Timezone
    sed -i "s/UTC/Asia\/Seoul/g" /etc/sysconfig/clock
    ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime

    # Install Packages
    yum install -y httpd php tree git htop jq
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

    # Setting SSH
    sed -i "s/^PasswordAuthentication no/PasswordAuthentication yes/g" /etc/ssh/sshd_config
    sed -i "s/^#PermitRootLogin yes/PermitRootLogin yes/g" /etc/ssh/sshd_config
    echo 'ec2-user:cn@sg!@' | chpasswd
    systemctl restart sshd
    EOF
  
  user_data_replace_on_change = true
  
}

resource "aws_instance" "lab_attacker" {
  ami                         = data.aws_ssm_parameter.ami.value
  instance_type               = var.MyInstanceType
  key_name                    = var.KeyName
  subnet_id                   = module.vpc.public_subnets[1]
  associate_public_ip_address = true
  private_ip                  = "192.168.2.100"
  vpc_security_group_ids      = [aws_security_group.cnasg_sec_group.id]

  tags = {
    Name = "LAB-ATTACKER"
  }

  user_data = <<-EOF
    #!/bin/bash
    hostnamectl --static set-hostname LAB-ATTACKER

    # Change Timezone
    sed -i "s/UTC/Asia\/Seoul/g" /etc/sysconfig/clock
    ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime

    # Install Packages
    yum install -y httpd php tree git htop jq sshpass
    wget https://github.com/mikefarah/yq/releases/latest/download/yq_linux_amd64 -O /usr/local/bin/yq
    chmod +x /usr/local/bin/yq

    # Install aws cli v2
    curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
    unzip awscliv2.zip >/dev/null 2>&1
    ./aws/install
    complete -C '/usr/local/bin/aws_completer' aws
    echo 'export AWS_PAGER=""' >> /etc/profile
    echo "export AWS_DEFAULT_REGION=${var.TargetRegion}" >> /etc/profile
    
    export NICKNAME=${var.NickName}
    echo "export NICKNAME=${var.NickName}" >> /etc/profile
    echo "export AMI_ID=${data.aws_ssm_parameter.ami.value}" >> /etc/profile
    EOF
  
  user_data_replace_on_change = true
  
}