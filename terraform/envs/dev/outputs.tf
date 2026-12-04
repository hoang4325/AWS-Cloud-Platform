output "vpc_id" {
  value = module.vpc.vpc_id
}

output "edge_instance_id" {
  value = module.ec2_edge.instance_id
}

output "edge_public_ip" {
  value = module.ec2_edge.public_ip
}

output "edge_private_ip" {
  value = module.ec2_edge.private_ip
}

output "ansible_ssm_bucket" {
  value = module.ec2_edge.ansible_ssm_bucket
}

output "ecr_repository_url" {
  value = module.ecr.repository_url
}

output "eks_cluster_name" {
  value = var.enable_eks ? module.eks[0].cluster_name : null
}

output "app_irsa_role_arn" {
  value = var.enable_eks ? module.eks[0].app_irsa_role_arn : null
}

output "app_s3_bucket" {
  value = var.enable_eks ? module.eks[0].app_s3_bucket : null
}

output "rds_endpoint" {
  value = var.enable_rds && var.enable_eks ? module.rds[0].db_endpoint : null
}

output "rds_password_ssm_param" {
  value = var.enable_rds && var.enable_eks ? module.rds[0].db_password_ssm_param : null
}

output "finops_lambda_function_name" {
  value = module.finops_lambda.function_name
}
