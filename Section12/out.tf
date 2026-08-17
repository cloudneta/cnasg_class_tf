output "lab_admin_ip" {
  value       = aws_instance.lab_admin.public_ip
  description = "The public IP of the LAB-ADMIN EC2 instance."
}

output "giga_coffee_ip" {
  value       = aws_instance.giga_coffee.public_ip
  description = "The public IP of the GIGA-COFFEE EC2 instance."
}

output "giga_alb_dns" {
  value = aws_lb.giga_alb.dns_name
}