output "lab_admin_ip" {
  value       = aws_instance.lab_admin.public_ip
  description = "The public IP of the LAB-ADMIN EC2 instance."
}

output "cn_portal_ip" {
  value       = aws_instance.cn_portal.public_ip
  description = "The public IP of the CN-PORTAL EC2 instance."
}

output "lab_attacker_ip" {
  value       = aws_instance.lab_attacker.public_ip
  description = "The public IP of the LAB-ATTACKER EC2 instance."
}