########################
# Provider Definitions #
########################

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

# 공통 user_data 조각: hostname, 편의설정, 타임존, 공통 패키지
# (k3s 설치는 각 인스턴스 user_data에서 개별 반복)
# Frontend/Backend 각 존: count.index==0 -> k3s server(Control+Data Plane), count.index==1 -> k3s agent(Data Plane, join)

########################
# LAB-ADMIN            #
# (Public / Teleport   #
#  Auth+Proxy는 수작업)  #
########################

resource "aws_instance" "lab_admin" {
  ami                         = data.aws_ssm_parameter.ami.value
  instance_type               = var.MyInstanceType
  key_name                    = var.KeyName
  subnet_id                   = module.vpc.public_subnets[0]
  associate_public_ip_address = true
  private_ip                  = "192.168.1.100"
  vpc_security_group_ids      = [aws_security_group.lab_admin_sec_group.id]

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
    dnf install -y tree git htop jq bind-utils lynx sshpass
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
    EOF

  user_data_replace_on_change = true
}

########################
# Frontend 존 (Private) #
# FRONT-01/02           #
########################

resource "aws_instance" "front" {
  count = 2

  ami                    = data.aws_ssm_parameter.ami.value
  instance_type          = var.NodeInstanceType
  key_name               = var.KeyName
  subnet_id              = module.vpc.private_subnets[0]
  private_ip             = "192.168.11.${100 + count.index}"
  vpc_security_group_ids = [aws_security_group.node_sec_group.id]

  tags = {
    Name = "FRONT-0${count.index + 1}"
    Env  = "frontend"
  }

  # count.index == 0 (FRONT-01) -> k3s server (Control Plane + Data Plane)
  # count.index == 1 (FRONT-02) -> k3s agent  (Data Plane only, FRONT-01에 join)
  user_data = <<-EOF
    #!/bin/bash
    hostnamectl --static set-hostname FRONT-0${count.index + 1}

    # Convenience
    echo 'alias vi=vim' >> /etc/profile
    echo "sudo su -" >> /home/ec2-user/.bashrc

    # Change Timezone
    sed -i "s/UTC/Asia\/Seoul/g" /etc/sysconfig/clock
    ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime

    # Install Packages
    dnf install -y tree git htop jq

    # Enable root password SSH login (Before 단계 - Teleport 적용 후 22번 포트 봉인 예정)
    echo "root:${var.NodePassword}" | chpasswd
    sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config
    sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
    if [ -d /etc/ssh/sshd_config.d ]; then
      sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config.d/*.conf 2>/dev/null || true
      sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config.d/*.conf 2>/dev/null || true
    fi
    systemctl restart sshd

    # Install k3s (고정 토큰 사용 - 실습 편의 목적, 실무에서는 지양)
    %{ if count.index == 0 ~}
    curl -sfL https://get.k3s.io | K3S_TOKEN="${var.K3sToken}" sh -

    # kubeconfig 클러스터/컨텍스트 이름 변경 (Frontend/Backend 구분용)
    for i in $(seq 1 30); do
      [ -f /etc/rancher/k3s/k3s.yaml ] && break
      sleep 5
    done
    sleep 5
    sed -i 's/name: default/name: k3s-frontend/g; s/cluster: default/cluster: k3s-frontend/g; s/user: default/user: k3s-frontend/g; s/current-context: default/current-context: k3s-frontend/g' /etc/rancher/k3s/k3s.yaml

    # kubectl 편의 설정
    echo 'export KUBECONFIG=/etc/rancher/k3s/k3s.yaml' >> /root/.bashrc
    echo 'source <(kubectl completion bash)' >> /root/.bashrc
    echo 'alias k=kubectl' >> /root/.bashrc
    echo 'complete -F __start_kubectl k' >> /root/.bashrc

    # kube-ps1 (프롬프트에 클러스터/네임스페이스 표시)
    git clone https://github.com/jonmosco/kube-ps1.git /root/kube-ps1
    cat <<'EOT' >> /root/.bashrc
    source /root/kube-ps1/kube-ps1.sh
    KUBE_PS1_SYMBOL_ENABLE=false
    KUBE_PS1_SUFFIX=') '
    PS1='$(kube_ps1)'$PS1
    EOT

    # kubecolor (AL2023 dnf 미지원 - GitHub Release 바이너리 직접 설치)
    KUBECOLOR_VERSION=$(curl -s https://api.github.com/repos/kubecolor/kubecolor/releases/latest | grep tag_name | cut -d '"' -f4 | sed 's/^v//')
    curl -Lo /tmp/kubecolor.tar.gz "https://github.com/kubecolor/kubecolor/releases/download/v$${KUBECOLOR_VERSION}/kubecolor_$${KUBECOLOR_VERSION}_linux_amd64.tar.gz"
    tar -xzf /tmp/kubecolor.tar.gz -C /tmp
    install -o root -g root -m 0755 /tmp/kubecolor /usr/local/bin/kubecolor
    echo 'alias kubectl=kubecolor' >> /root/.bashrc
    echo 'complete -o default -F __start_kubectl kubecolor' >> /root/.bashrc

    # 도서관 포털(nginx+PHP+MariaDB 연동) 매니페스트 배포 - ConfigMap 방식
    mkdir -p /root/manifests
    echo "${base64encode(file("manifests/library-portal.yaml"))}" | base64 -d > /root/manifests/library-portal.yaml
    export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
    for i in $(seq 1 30); do
      kubectl apply -f /root/manifests/library-portal.yaml && break
      sleep 10
    done
    %{ else ~}
    curl -sfL https://get.k3s.io | K3S_URL="https://192.168.11.100:6443" K3S_TOKEN="${var.K3sToken}" sh -
    %{ endif ~}
    EOF

  user_data_replace_on_change = true
}

########################
# Backend 존 (Private)  #
# BACK-01/02            #
########################

resource "aws_instance" "back" {
  count = 2

  ami                    = data.aws_ssm_parameter.ami.value
  instance_type          = var.NodeInstanceType
  key_name               = var.KeyName
  subnet_id              = module.vpc.private_subnets[1]
  private_ip             = "192.168.12.${100 + count.index}"
  vpc_security_group_ids = [aws_security_group.node_sec_group.id]

  tags = {
    Name = "BACK-0${count.index + 1}"
    Env  = "backend"
  }

  # count.index == 0 (BACK-01) -> k3s server (Control Plane + Data Plane)
  # count.index == 1 (BACK-02) -> k3s agent  (Data Plane only, BACK-01에 join)
  user_data = <<-EOF
    #!/bin/bash
    hostnamectl --static set-hostname BACK-0${count.index + 1}

    # Convenience
    echo 'alias vi=vim' >> /etc/profile
    echo "sudo su -" >> /home/ec2-user/.bashrc

    # Change Timezone
    sed -i "s/UTC/Asia\/Seoul/g" /etc/sysconfig/clock
    ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime

    # Install Packages
    dnf install -y tree git htop jq mariadb105

    # Enable root password SSH login (Before 단계 - Teleport 적용 후 22번 포트 봉인 예정)
    echo "root:${var.NodePassword}" | chpasswd
    sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config
    sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
    if [ -d /etc/ssh/sshd_config.d ]; then
      sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config.d/*.conf 2>/dev/null || true
      sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config.d/*.conf 2>/dev/null || true
    fi
    systemctl restart sshd

    # Install k3s (고정 토큰 사용 - 실습 편의 목적, 실무에서는 지양)
    %{ if count.index == 0 ~}
    curl -sfL https://get.k3s.io | K3S_TOKEN="${var.K3sToken}" sh -

    # kubeconfig 클러스터/컨텍스트 이름 변경 (Frontend/Backend 구분용)
    for i in $(seq 1 30); do
      [ -f /etc/rancher/k3s/k3s.yaml ] && break
      sleep 5
    done
    sleep 5
    sed -i 's/name: default/name: k3s-backend/g; s/cluster: default/cluster: k3s-backend/g; s/user: default/user: k3s-backend/g; s/current-context: default/current-context: k3s-backend/g' /etc/rancher/k3s/k3s.yaml

    # kubectl 편의 설정 (KUBECONFIG export가 kube-ps1보다 먼저 와야 함)
    echo 'export KUBECONFIG=/etc/rancher/k3s/k3s.yaml' >> /root/.bashrc
    echo 'source <(kubectl completion bash)' >> /root/.bashrc
    echo 'alias k=kubectl' >> /root/.bashrc
    echo 'complete -F __start_kubectl k' >> /root/.bashrc

    # kube-ps1 (프롬프트에 클러스터/네임스페이스 표시)
    git clone https://github.com/jonmosco/kube-ps1.git /root/kube-ps1
    cat <<'EOT' >> /root/.bashrc
    source /root/kube-ps1/kube-ps1.sh
    KUBE_PS1_SYMBOL_ENABLE=false
    KUBE_PS1_SUFFIX=') '
    PS1='$(kube_ps1)'$PS1
    EOT

    # kubecolor (AL2023 dnf 미지원 - GitHub Release 바이너리 직접 설치)
    KUBECOLOR_VERSION=$(curl -s https://api.github.com/repos/kubecolor/kubecolor/releases/latest | grep tag_name | cut -d '"' -f4 | sed 's/^v//')
    curl -Lo /tmp/kubecolor.tar.gz "https://github.com/kubecolor/kubecolor/releases/download/v$${KUBECOLOR_VERSION}/kubecolor_$${KUBECOLOR_VERSION}_linux_amd64.tar.gz"
    tar -xzf /tmp/kubecolor.tar.gz -C /tmp
    install -o root -g root -m 0755 /tmp/kubecolor /usr/local/bin/kubecolor
    echo 'alias kubectl=kubecolor' >> /root/.bashrc
    echo 'complete -o default -F __start_kubectl kubecolor' >> /root/.bashrc

    # MariaDB(도서관 DB) 매니페스트 배포 - ConfigMap 방식 초기화 SQL 포함
    mkdir -p /root/manifests
    echo "${base64encode(file("manifests/library-db.yaml"))}" | base64 -d > /root/manifests/library-db.yaml
    export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
    for i in $(seq 1 30); do
      kubectl apply -f /root/manifests/library-db.yaml && break
      sleep 10
    done
    %{ else ~}
    curl -sfL https://get.k3s.io | K3S_URL="https://192.168.12.100:6443" K3S_TOKEN="${var.K3sToken}" sh -
    %{ endif ~}
    EOF

  user_data_replace_on_change = true
}
