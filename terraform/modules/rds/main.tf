resource "random_password" "db_password" {
  length           = 20
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

resource "aws_ssm_parameter" "db_password" {
  name  = "/${var.name_prefix}/rds/password"
  type  = "SecureString"
  value = random_password.db_password.result
}

resource "aws_db_subnet_group" "main" {
  name       = "${var.name_prefix}-rds-subnet-group"
  subnet_ids = var.private_data_subnet_ids
}

resource "aws_security_group" "rds_sg" {
  name        = "${var.name_prefix}-rds-sg"
  description = "Chi cho phep cong PostgreSQL 5432 tu EKS Worker Nodes"
  vpc_id      = var.vpc_id

  ingress {
    description     = "PostgreSQL from EKS Nodes SG only"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = var.allowed_security_group_ids
  }

  tags = { Name = "${var.name_prefix}-rds-sg" }
}

resource "aws_db_instance" "postgres" {
  identifier              = "${var.name_prefix}-postgres"
  engine                  = "postgres"
  engine_version          = "16.11"
  instance_class          = var.instance_class
  allocated_storage       = 20
  storage_type            = "gp3"
  storage_encrypted       = true
  db_name                 = "appdb"
  username                = "appadmin"
  password                = random_password.db_password.result
  db_subnet_group_name    = aws_db_subnet_group.main.name
  vpc_security_group_ids  = [aws_security_group.rds_sg.id]
  publicly_accessible     = false # Cach ly tuyet doi khoi Internet
  multi_az                = var.multi_az
  backup_retention_period = var.multi_az ? 7 : 1
  skip_final_snapshot     = var.skip_final_snapshot
  deletion_protection     = var.multi_az # Chi bao ve xoa o prod
}
