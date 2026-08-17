output "lab_admin_ip" {
  value       = aws_instance.lab_admin.public_ip
  description = "The public IP of the LAB-ADMIN EC2 instance. (Teleport Proxy nip.io 도메인 조립에 사용)"
}

output "front_private_ips" {
  value       = aws_instance.front[*].private_ip
  description = "Private IPs of FRONT-01/02/03."
}

output "back_private_ips" {
  value       = aws_instance.back[*].private_ip
  description = "Private IPs of BACK-01/02/03."
}
