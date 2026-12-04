vpc_cidr            = "10.0.0.0/16"
azs                 = ["ap-southeast-1a", "ap-southeast-1b"]
public_subnet_cidrs = ["10.0.1.0/24", "10.0.2.0/24"]
private_app_cidrs   = ["10.0.8.0/22", "10.0.12.0/22"]
private_data_cidrs  = ["10.0.20.0/24", "10.0.21.0/24"]

# Chang 3 Pha B: bat NAT Gateway (single), EKS (Spot) va RDS PostgreSQL
enable_nat_gateway = true
single_nat_gateway = true
enable_eks         = true
enable_rds         = true
edge_instance_type = "t3.micro"
auto_stop          = true
