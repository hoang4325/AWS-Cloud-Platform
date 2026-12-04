variable "name_prefix" { type = string }
variable "environment" { type = string }
variable "eks_cluster_name" {
  type    = string
  default = ""
}
variable "eks_nodegroup_name" {
  type    = string
  default = ""
}
