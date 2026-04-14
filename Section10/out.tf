output "lab_admin_ip" {
  value       = aws_instance.lab_admin.public_ip
  description = "The public IP of the LAB-ADMIN EC2 instance."
}

output "lab_user_ip" {
  value       = aws_instance.lab_user.public_ip
  description = "The public IP of the LAB-USER EC2 instance."
}