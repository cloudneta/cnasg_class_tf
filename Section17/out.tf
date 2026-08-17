output "cn_admin_ip" {
  value       = aws_instance.cn_admin.public_ip
  description = "The public IP of the CN-ADMIN EC2 instance."
}

output "cn_worker_ip" {
  value       = aws_instance.cn_worker.public_ip
  description = "The public IP of the CN-WORKER EC2 instance."
}

output "cn_attacker_ip" {
  value       = aws_instance.cn_attacker.public_ip
  description = "The public IP of the CN-ATTACKER EC2 instance."
}