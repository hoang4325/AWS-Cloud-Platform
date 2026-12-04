module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.31"

  cluster_name    = "${var.name_prefix}-eks"
  cluster_version = var.cluster_version

  vpc_id                   = var.vpc_id
  subnet_ids               = var.private_app_subnet_ids
  control_plane_subnet_ids = var.private_app_subnet_ids

  # Cho phep kubectl tu may ca nhan trong lab; prod se siet endpoint_public_access_cidrs ve VPN/CI
  cluster_endpoint_public_access  = true
  cluster_endpoint_private_access = true

  # Tu dong cap quyen admin EKS Access Entry cho IAM User dang chay Terraform
  enable_cluster_creator_admin_permissions = true
  enable_irsa                              = true

  cluster_addons = {
    coredns                = { most_recent = true }
    kube-proxy             = { most_recent = true }
    vpc-cni                = { most_recent = true }
    eks-pod-identity-agent = { most_recent = true }
  }

  eks_managed_node_groups = {
    app_nodes = {
      name                     = "${var.name_prefix}-nodes"
      iam_role_use_name_prefix = false
      iam_role_name            = "${var.name_prefix}-eks-node-role"
      instance_types           = var.node_instance_types
      capacity_type  = var.node_capacity_type

      min_size     = 0 # Cho phep Lambda FinOps scale ve 0 ngoai gio lam viec
      max_size     = 4
      desired_size = var.node_desired_size

      tags = {
        AutoStop = tostring(var.auto_stop)
      }
    }
  }
}

# S3 Bucket du lieu cho ung dung de chung minh IRSA (Zero Access Keys)
resource "aws_s3_bucket" "app_data" {
  bucket_prefix = "${var.name_prefix}-app-data-"
  force_destroy = true
}

resource "aws_s3_bucket_public_access_block" "app_data" {
  bucket                  = aws_s3_bucket.app_data.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "app_data" {
  bucket = aws_s3_bucket.app_data.id
  rule {
    id     = "archive-and-expire"
    status = "Enabled"
    filter {}
    transition {
      days          = 30
      storage_class = "GLACIER"
    }
    expiration {
      days = 90
    }
  }
}

# IAM Role for Service Account (IRSA): Chi cho phep dung ServiceAccount "app-sa" o namespace "default"
resource "aws_iam_role" "app_irsa" {
  name = "${var.name_prefix}-app-irsa-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Federated = module.eks.oidc_provider_arn
      }
      Action = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "${module.eks.oidc_provider}:aud" = "sts.amazonaws.com"
          "${module.eks.oidc_provider}:sub" = "system:serviceaccount:default:app-sa"
        }
      }
    }]
  })
}

resource "aws_iam_role_policy" "app_irsa_s3" {
  name = "${var.name_prefix}-app-irsa-s3"
  role = aws_iam_role.app_irsa.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:ListBucket", "s3:GetObject"]
      Resource = [aws_s3_bucket.app_data.arn, "${aws_s3_bucket.app_data.arn}/*"]
    }]
  })
}
