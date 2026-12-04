output "cluster_name" {
  value = module.eks.cluster_name
}

output "node_security_group_id" {
  value = module.eks.node_security_group_id
}

output "app_irsa_role_arn" {
  value = aws_iam_role.app_irsa.arn
}

output "app_s3_bucket" {
  value = aws_s3_bucket.app_data.bucket
}

output "nodegroup_name" {
  value = split(":", module.eks.eks_managed_node_groups["app_nodes"].node_group_id)[1]
}
