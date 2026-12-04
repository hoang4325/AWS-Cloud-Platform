variable "aws_region" {
  type    = string
  default = "ap-southeast-1"
}

variable "project_name" {
  type    = string
  default = "cloud-platform"
}

variable "environment" {
  type    = string
  default = "prod"
}

variable "vpc_cidr" {
  type = string
}
variable "azs" {
  type = list(string)
}
variable "public_subnet_cidrs" {
  type = list(string)
}
variable "private_app_cidrs" {
  type = list(string)
}
variable "private_data_cidrs" {
  type = list(string)
}
variable "enable_nat_gateway" {
  type = bool
}
variable "single_nat_gateway" {
  type = bool
}
variable "edge_instance_type" {
  type = string
}
variable "auto_stop" {
  type = bool
}

variable "enable_eks" {
  type    = bool
  default = false
}

variable "enable_rds" {
  type    = bool
  default = false
}
