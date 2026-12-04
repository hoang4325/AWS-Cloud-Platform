# Dai CIDR 10.1.0.0/16 khong trung lap voi dev (10.0.0.0/16) -> san sang cho VPC Peering / Transit Gateway
vpc_cidr            = "10.1.0.0/16"
azs                 = ["ap-southeast-1a", "ap-southeast-1b"]
public_subnet_cidrs = ["10.1.1.0/24", "10.1.2.0/24"]
private_app_cidrs   = ["10.1.8.0/22", "10.1.12.0/22"]
private_data_cidrs  = ["10.1.20.0/24", "10.1.21.0/24"]

# Chuan Production: 2 NAT Gateway o 2 AZ (HA + tranh phi Cross-AZ), cam AutoStop
enable_nat_gateway = true
single_nat_gateway = false
edge_instance_type = "t3.small"
auto_stop          = false
