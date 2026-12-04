variable "name_prefix" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "vpc_cidr" {
  type = string
}

variable "public_subnet_id" {
  type = string
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "auto_stop" {
  description = "Gan tag cho Lambda FinOps tu dong tat may ngoai gio (chi bat o dev)"
  type        = bool
  default     = true
}
