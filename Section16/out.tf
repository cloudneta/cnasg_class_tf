output "lab_admin_ip" {
  value       = aws_instance.lab_admin.public_ip
  description = "The public IP of the LAB-ADMIN EC2 instance."
}
