########################
# Provider Definitions #
########################

provider "aws" {
  region = var.TargetRegion
}

######################
# EC2 Instance Setup #
######################

data "aws_ssm_parameter" "ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# ---------------------------
# CN-ADMIN (관리자/방어자)
# ---------------------------
resource "aws_instance" "cn_admin" {
  ami                         = data.aws_ssm_parameter.ami.value
  instance_type               = var.MyInstanceType
  key_name                    = var.KeyName
  subnet_id                   = module.vpc.public_subnets[0]
  associate_public_ip_address = true
  private_ip                  = "192.168.1.100"
  vpc_security_group_ids      = [aws_security_group.cnasg_sec_group.id]

  tags = {
    Name = "CN-ADMIN"
  }

  user_data = <<-EOF
    #!/bin/bash
    hostnamectl --static set-hostname CN-ADMIN

    echo 'alias vi=vim' >> /etc/profile
    echo "sudo su -" >> /home/ec2-user/.bashrc

    sed -i "s/UTC/Asia\/Seoul/g" /etc/sysconfig/clock
    ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime

    dnf install -y httpd php tree git htop jq
    wget https://github.com/mikefarah/yq/releases/latest/download/yq_linux_amd64 -O /usr/local/bin/yq
    chmod +x /usr/local/bin/yq

    echo 'export AWS_PAGER=""' >> /etc/profile
    echo "export AWS_DEFAULT_REGION=${var.TargetRegion}" >> /etc/profile

    aws configure set aws_access_key_id ${var.MyIamUserAccessKeyID}
    aws configure set aws_secret_access_key ${var.MyIamUserSecretAccessKey}
    aws configure set default.region ${var.TargetRegion}
    export NICKNAME=${var.NickName}
    echo "export NICKNAME=${var.NickName}" >> /etc/profile
    export ACCOUNT_ID=$(aws sts get-caller-identity --query 'Account' --output text)
    echo "export ACCOUNT_ID=$(aws sts get-caller-identity --query 'Account' --output text)" >> /etc/profile
  EOF

  user_data_replace_on_change = true
}

# ---------------------------------------------
# CN-WORKER (침해 가정 워크로드, Case 1·4 무대)
# ---------------------------------------------
resource "aws_instance" "cn_worker" {
  ami                         = data.aws_ssm_parameter.ami.value
  instance_type               = var.MyInstanceType
  key_name                    = var.KeyName
  subnet_id                   = module.vpc.public_subnets[0]
  associate_public_ip_address = true
  private_ip                  = "192.168.1.101"
  vpc_security_group_ids      = [aws_security_group.cnasg_sec_group.id]
  iam_instance_profile        = aws_iam_instance_profile.cn_worker_profile.name

  tags = {
    Name = "CN-WORKER"
  }

  user_data = <<-EOF
    #!/bin/bash
    hostnamectl --static set-hostname CN-WORKER

    sed -i "s/UTC/Asia\/Seoul/g" /etc/sysconfig/clock
    ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime

    # Case 1(dig 명령어)용 패키지 - AL2023 표준 AMI 기본 포함 여부 불확실하여 명시적 설치
    dnf install -y bind-utils

    # "주기적으로 뭔가 처리하는 배치 워커"처럼 보이도록 더미 잡 등록
    cat > /usr/local/bin/cn-worker-job.sh << 'SCRIPT'
    #!/bin/bash
    echo "$(date '+%F %T'): batch job running" >> /var/log/cn-worker.log
    SCRIPT
    chmod +x /usr/local/bin/cn-worker-job.sh
    echo "*/5 * * * * root /usr/local/bin/cn-worker-job.sh" > /etc/cron.d/cn-worker-job
  EOF

  user_data_replace_on_change = true
}

# -------------------------------------------------
# CN-ATTACKER (Case 2·3 실행 - 탈취한 자격증명 사용)
# -------------------------------------------------
resource "aws_instance" "cn_attacker" {
  ami                         = data.aws_ssm_parameter.ami.value
  instance_type               = var.MyInstanceType
  key_name                    = var.KeyName
  subnet_id                   = module.vpc.public_subnets[0]
  associate_public_ip_address = true
  private_ip                  = "192.168.1.102"
  vpc_security_group_ids      = [aws_security_group.cnasg_sec_group.id]

  tags = {
    Name = "CN-ATTACKER"
  }

  user_data = <<-EOF
    #!/bin/bash
    hostnamectl --static set-hostname CN-ATTACKER
    sed -i "s/UTC/Asia\/Seoul/g" /etc/sysconfig/clock
    ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime

    echo 'export AWS_PAGER=""' >> /etc/profile
    echo "export AWS_DEFAULT_REGION=${var.TargetRegion}" >> /etc/profile
    echo "export NICKNAME=${var.NickName}" >> /etc/profile
  EOF

  user_data_replace_on_change = true
}