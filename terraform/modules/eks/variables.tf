variable "name_prefix" { type = string }
variable "vpc_id" { type = string }
variable "private_app_subnet_ids" { type = list(string) }
variable "cluster_version" {
  type    = string
  default = "1.32" # Kiem tra bang aws eks describe-cluster-versions neu can cap nhat
}
variable "node_instance_types" {
  type    = list(string)
  default = ["t3.medium"]
}
variable "node_capacity_type" {
  type    = string
  default = "SPOT"
}
variable "node_desired_size" {
  type    = number
  default = 2
}
variable "auto_stop" {
  type    = bool
  default = true
}
