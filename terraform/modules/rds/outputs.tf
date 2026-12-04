output "db_endpoint" {
  value = aws_db_instance.postgres.address
}

output "db_name" {
  value = aws_db_instance.postgres.db_name
}

output "db_username" {
  value = aws_db_instance.postgres.username
}

output "db_password_ssm_param" {
  value = aws_ssm_parameter.db_password.name
}
