variable "name_prefix" {
  description = "Tien to dat ten tai nguyen theo du an va moi truong"
  type        = string
}

variable "vpc_cidr" {
  description = "Dai IP chinh cua VPC"
  type        = string
}

variable "azs" {
  description = "Danh sach Availability Zones"
  type        = list(string)
}

variable "public_subnet_cidrs" {
  description = "Danh sach CIDR cho Public Subnets (ALB, NAT, Edge EC2)"
  type        = list(string)
}

variable "private_app_cidrs" {
  description = "Danh sach CIDR cho Private App Subnets (EKS Nodes & Pods)"
  type        = list(string)
}

variable "private_data_cidrs" {
  description = "Danh sach CIDR cho Private Data Subnets (RDS)"
  type        = list(string)
}

variable "enable_nat_gateway" {
  description = "Bat/tat NAT Gateway de kiem soat chi phi moi truong lab"
  type        = bool
  default     = false
}

variable "single_nat_gateway" {
  description = "True: dung 1 NAT chung cho dev; False: 1 NAT moi AZ cho prod"
  type        = bool
  default     = true
}
