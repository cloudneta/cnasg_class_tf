#!/bin/bash
set -e

hostnamectl --static set-hostname ${hostname}

# Config convenience
echo 'alias vi=vim' >> /etc/profile
echo "sudo su -" >> /home/ec2-user/.bashrc

# Change Timezone
sed -i "s/UTC/Asia\/Seoul/g" /etc/sysconfig/clock
ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime

# Install Packages
yum install -y httpd php php-mysqlnd tree git htop jq
wget https://github.com/mikefarah/yq/releases/latest/download/yq_linux_amd64 -O /usr/local/bin/yq
chmod +x /usr/local/bin/yq

# Web
systemctl enable --now httpd

# index.php 주입
cat >/var/www/html/index.php <<'PHP'
${index_php}
PHP

chown root:root /var/www/html/index.php
chmod 644 /var/www/html/index.php

# Setting SSH
sed -i "s/^PasswordAuthentication no/PasswordAuthentication yes/g" /etc/ssh/sshd_config
sed -i "s/^#PermitRootLogin yes/PermitRootLogin yes/g" /etc/ssh/sshd_config
echo "ec2-user:${ssh_pass}" | chpasswd
systemctl restart sshd

systemctl restart httpd