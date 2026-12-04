output "instance_id" {
  value = aws_instance.edge.id
}

output "public_ip" {
  value = aws_instance.edge.public_ip
}

output "private_ip" {
  value = aws_instance.edge.private_ip
}

output "security_group_id" {
  value = aws_security_group.edge_sg.id
}

output "ansible_ssm_bucket" {
  value = aws_s3_bucket.ansible_ssm.bucket
}
