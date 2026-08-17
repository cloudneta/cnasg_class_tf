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
    dnf install -y httpd php tree git htop jq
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

    # bf-attack.py
    curl -o /root/password.txt https://raw.githubusercontent.com/cloudneta/ongja/refs/heads/main/password.txt
    curl -o /root/bf-attack.py https://raw.githubusercontent.com/cloudneta/ongja/refs/heads/main/bf-attack.py
    EOF
  
  user_data_replace_on_change = true
  
}

resource "aws_instance" "giga_coffee" {
  ami                         = data.aws_ssm_parameter.ami.value
  instance_type               = var.MyInstanceType2
  key_name                    = var.KeyName
  subnet_id                   = module.vpc.public_subnets[1]
  associate_public_ip_address = true
  private_ip                  = "192.168.2.100"
  vpc_security_group_ids      = [aws_security_group.giga_sec_group.id]

  tags = {
    Name = "GIGA-COFFEE"
  }

  user_data = <<-EOF
    #!/bin/bash
    hostnamectl --static set-hostname GIGA-COFFEE

    # Convenience
    echo 'alias vi=vim' >> /etc/profile
    echo "sudo su -" >> /home/ec2-user/.bashrc

    # Change Timezone
    sed -i "s/UTC/Asia\/Seoul/g" /etc/sysconfig/clock
    ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime

    # Install Packages
    dnf install -y httpd php tree git htop jq python3-pip sqlite
    wget https://github.com/mikefarah/yq/releases/latest/download/yq_linux_amd64 -O /usr/local/bin/yq
    chmod +x /usr/local/bin/yq

    # Web Application
    mkdir -p /root/giga-coffee
    pip3 install flask lxml
    curl -o /root/giga-coffee/app.py https://raw.githubusercontent.com/cloudneta/ongja/refs/heads/main/app.py
    EOF
  
  user_data_replace_on_change = true
  
}



#############
# ALB Setup #
#############

# Target Group 생성
resource "aws_lb_target_group" "giga_tg" {
  name     = "giga-coffee-tg"
  port     = 18080
  protocol = "HTTP"
  vpc_id   = module.vpc.vpc_id

  health_check {
    path = "/"
    port = "18080"
  }
}

# Target Group에 EC2 인스턴스 추가(GIGA-COFFEE)
resource "aws_lb_target_group_attachment" "giga_attach" {
  target_group_arn = aws_lb_target_group.giga_tg.arn
  target_id        = aws_instance.giga_coffee.id
  port             = 18080
}

# ALB 생성
resource "aws_lb" "giga_alb" {

  name               = "giga-coffee-alb"
  internal           = false
  load_balancer_type = "application"

  security_groups = [
    aws_security_group.alb_sec_group.id
  ]

  subnets = [
    module.vpc.public_subnets[0],
    module.vpc.public_subnets[1]
  ]
}

# 리스너 생성
resource "aws_lb_listener" "giga_listener" {

  load_balancer_arn = aws_lb.giga_alb.arn

  port     = 18080
  protocol = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.giga_tg.arn
  }
}
