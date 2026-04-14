output "bastion_host_ip" {
  value       = aws_instance.bastion_host.public_ip
  description = "The public IP of the BASTION-HOST EC2 instance."
}

output "db_api_host_ip" {
  value       = aws_instance.db_api_host.public_ip
  description = "The public IP of the DB-API EC2 instance."
}