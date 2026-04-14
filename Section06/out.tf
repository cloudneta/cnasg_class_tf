output "consoleme_host_ip" {
  value       = aws_instance.consoleme_host.public_ip
  description = "The public IP of the CONSOLEME-HOST EC2 instance."
}
