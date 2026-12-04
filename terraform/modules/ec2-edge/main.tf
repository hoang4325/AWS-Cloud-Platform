data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical chinh chu

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

resource "aws_iam_role" "edge_role" {
  name = "${var.name_prefix}-edge-ssm-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm_core" {
  role       = aws_iam_role.edge_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "edge_profile" {
  name = "${var.name_prefix}-edge-profile"
  role = aws_iam_role.edge_role.name
}

resource "aws_security_group" "edge_sg" {
  name        = "${var.name_prefix}-edge-sg"
  description = "Cho phep HTTP/HTTPS tu Internet va Exporter tu noi bo VPC (Zero-SSH)"
  vpc_id      = var.vpc_id

  ingress {
    description = "HTTP from Internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS from Internet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Prometheus Node Exporter from VPC only"
    from_port   = 9100
    to_port     = 9100
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  ingress {
    description = "Prometheus Nginx Exporter from VPC only"
    from_port   = 9113
    to_port     = 9113
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  egress {
    description = "Allow outbound traffic (SSM 443, apt update, upstream proxy)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.name_prefix}-edge-sg"
  }
}

resource "aws_instance" "edge" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = var.public_subnet_id
  vpc_security_group_ids = [aws_security_group.edge_sg.id]
  iam_instance_profile   = aws_iam_instance_profile.edge_profile.name

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # Bat buoc IMDSv2
    http_put_response_hop_limit = 1
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 20
    encrypted   = true
  }

  tags = {
    Name     = "${var.name_prefix}-edge-proxy"
    Role     = "edge-proxy" # Tag cho Ansible Dynamic Inventory o Chang 2
    AutoStop = tostring(var.auto_stop)
  }
}

# S3 Bucket tam phuc vu Ansible truyen file qua AWS SSM (tach biet hoan toan voi tfstate)
resource "aws_s3_bucket" "ansible_ssm" {
  bucket_prefix = "${var.name_prefix}-ansible-ssm-"
  force_destroy = true # Cho phep terraform destroy don sach du con file tam
}

resource "aws_s3_bucket_public_access_block" "ansible_ssm" {
  bucket                  = aws_s3_bucket.ansible_ssm.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "ansible_ssm" {
  bucket = aws_s3_bucket.ansible_ssm.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "ansible_ssm" {
  bucket = aws_s3_bucket.ansible_ssm.id
  rule {
    id     = "auto-cleanup-staging"
    status = "Enabled"
    expiration {
      days = 1 # Tu dong xoa file tam sau 24h de chi phi gan bang 0
    }
    filter {
      prefix = "logs/"
    }
  }
}

# Cap quyen Least-Privilege cho EC2 Edge chi thao tac tren dung bucket staging nay
resource "aws_iam_role_policy" "edge_ssm_s3" {
  name = "${var.name_prefix}-edge-ssm-s3-policy"
  role = aws_iam_role.edge_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:GetEncryptionConfiguration"
        ]
        Resource = "${aws_s3_bucket.ansible_ssm.arn}/*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket",
          "s3:GetBucketLocation"
        ]
        Resource = aws_s3_bucket.ansible_ssm.arn
      }
    ]
  })
}
