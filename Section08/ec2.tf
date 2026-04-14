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

################
# FE Instances #
################

# Bastion Host (FE Public Subnet)
resource "aws_instance" "bastion_host" {
  ami                         = data.aws_ssm_parameter.ami.value
  instance_type               = var.MyInstanceType
  key_name                    = var.KeyName
  subnet_id                   = module.fe-vpc.public_subnets[0]
  associate_public_ip_address = true
  private_ip                  = "192.168.1.100"
  vpc_security_group_ids      = [aws_security_group.bastion_sec_group.id]

  tags = {
    Name = "BASTION-HOST"
  }

  user_data = <<-EOF
    #!/bin/bash
    hostnamectl --static set-hostname BASTION-HOST

    # Config convenience
    echo 'alias vi=vim' >> /etc/profile
    echo "sudo su -" >> /home/ec2-user/.bashrc

    # Change Timezone
    sed -i "s/UTC/Asia\/Seoul/g" /etc/sysconfig/clock
    ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime

    # Install Packages
    yum install -y httpd php tree git htop jq unzip sshpass
    wget https://github.com/mikefarah/yq/releases/latest/download/yq_linux_amd64 -O /usr/local/bin/yq
    chmod +x /usr/local/bin/yq

    echo 'export AWS_PAGER=""' >> /etc/profile
    echo "export AWS_DEFAULT_REGION=${var.TargetRegion}" >> /etc/profile

    # IAM User Credentials (LAB 용도)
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

# WEB1 (FE Private Subnet)
resource "aws_instance" "web1_host" {
  ami                         = data.aws_ssm_parameter.ami.value
  instance_type               = var.MyInstanceType
  key_name                    = var.KeyName
  subnet_id                   = module.fe-vpc.private_subnets[0]
  associate_public_ip_address = false
  private_ip                  = "192.168.11.100"
  vpc_security_group_ids      = [aws_security_group.web1_sec_group.id]

  tags = {
    Name = "WEB1"
  }

  user_data = templatefile("${path.module}/web_userdata.sh.tpl", {
    hostname   = "WEB1"
    index_php  = file("${path.module}/index.php")
    ssh_pass   = "cn@sg!@"
  })

  user_data_replace_on_change = true
}

# WEB2 (FE Private Subnet)
resource "aws_instance" "web2_host" {
  ami                         = data.aws_ssm_parameter.ami.value
  instance_type               = var.MyInstanceType
  key_name                    = var.KeyName
  subnet_id                   = module.fe-vpc.private_subnets[0]
  associate_public_ip_address = false
  private_ip                  = "192.168.11.200"
  vpc_security_group_ids      = [aws_security_group.web2_sec_group.id]

  tags = {
    Name = "WEB2"
  }

  user_data = templatefile("${path.module}/web_userdata.sh.tpl", {
    hostname   = "WEB2"
    index_php  = file("${path.module}/index.php")
    ssh_pass   = "cn@sg!@"
  })

  user_data_replace_on_change = true
}

################
# BE Instances #
################

# DB_API (BE Public Subnet) - PrivateLink/NLB Target
resource "aws_instance" "db_api_host" {
  ami                         = data.aws_ssm_parameter.ami.value
  instance_type               = var.MyInstanceType
  key_name                    = var.KeyName
  subnet_id                   = module.be-vpc.public_subnets[0]
  associate_public_ip_address = true
  private_ip                  = "10.10.1.100"
  vpc_security_group_ids      = [aws_security_group.db_api_sec_group.id]

  tags = {
    Name = "DB-API"
  }

  user_data = <<-EOF
    #!/bin/bash
    set -e

    hostnamectl --static set-hostname DB-API

    # Convenience
    echo 'alias vi=vim' >> /etc/profile
    echo "sudo su -" >> /home/ec2-user/.bashrc

    # Timezone
    ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime

    # Packages
    yum install -y httpd php php-mysqlnd tree git htop jq wget mariadb105

    # yq
    wget -q https://github.com/mikefarah/yq/releases/latest/download/yq_linux_amd64 -O /usr/local/bin/yq
    chmod +x /usr/local/bin/yq

    # Apache 기본 설정
    echo "ServerName localhost" > /etc/httpd/conf.d/servername.conf

    # API Endpoint: /products.php
    cat > /var/www/html/products.php <<'PHP'
    <?php
    header('Content-Type: application/json; charset=utf-8');

    $db_host = getenv('DB_HOST');
    $db_user = getenv('DB_USER');
    $db_pass = getenv('DB_PASS');
    $db_name = getenv('DB_NAME');
    $db_port = getenv('DB_PORT') ?: 3306;

    if (!$db_host || !$db_user || !$db_pass || !$db_name) {
      http_response_code(500);
      echo json_encode(["error" => "DB env not set"], JSON_UNESCAPED_UNICODE);
      exit;
    }

    $conn = @new mysqli($db_host, $db_user, $db_pass, $db_name, (int)$db_port);
    if ($conn->connect_error) {
      http_response_code(500);
      echo json_encode(["error" => $conn->connect_error], JSON_UNESCAPED_UNICODE);
      exit;
    }

    $res = $conn->query("SELECT name, price FROM products ORDER BY price ASC, name ASC");
    $out = [];
    if ($res) {
      while ($row = $res->fetch_assoc()) $out[] = $row;
      $res->free();
    } else {
      http_response_code(500);
      echo json_encode(["error" => $conn->error], JSON_UNESCAPED_UNICODE);
      $conn->close();
      exit;
    }

    $conn->close();
    echo json_encode($out, JSON_UNESCAPED_UNICODE);
    PHP
    chmod 644 /var/www/html/products.php

    systemctl enable --now httpd
  EOF

  user_data_replace_on_change = true
}
