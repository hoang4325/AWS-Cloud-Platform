locals {
  name_prefix = "${var.project_name}-${var.environment}"
}

module "vpc" {
  source = "../../modules/vpc"

  name_prefix         = local.name_prefix
  vpc_cidr            = var.vpc_cidr
  azs                 = var.azs
  public_subnet_cidrs = var.public_subnet_cidrs
  private_app_cidrs   = var.private_app_cidrs
  private_data_cidrs  = var.private_data_cidrs
  enable_nat_gateway  = var.enable_nat_gateway
  single_nat_gateway  = var.single_nat_gateway
}

module "ec2_edge" {
  source = "../../modules/ec2-edge"

  name_prefix      = local.name_prefix
  vpc_id           = module.vpc.vpc_id
  vpc_cidr         = module.vpc.vpc_cidr
  public_subnet_id = module.vpc.public_subnet_ids[0]
  instance_type    = var.edge_instance_type
  auto_stop        = var.auto_stop
}

module "ecr" {
  source      = "../../modules/ecr"
  name_prefix = local.name_prefix
}

module "eks" {
  count  = var.enable_eks ? 1 : 0
  source = "../../modules/eks"

  name_prefix            = local.name_prefix
  vpc_id                 = module.vpc.vpc_id
  private_app_subnet_ids = module.vpc.private_app_subnet_ids
  node_instance_types    = ["c7i-flex.large"] # Free-tier eligible (2 vCPU, 4GB RAM) tren tai khoan AWS Free Tier
  node_capacity_type     = "ON_DEMAND"
  node_desired_size      = 2
  auto_stop              = var.auto_stop
}

module "rds" {
  count  = var.enable_rds && var.enable_eks ? 1 : 0
  source = "../../modules/rds"

  name_prefix                = local.name_prefix
  vpc_id                     = module.vpc.vpc_id
  private_data_subnet_ids    = module.vpc.private_data_subnet_ids
  allowed_security_group_ids = [module.eks[0].node_security_group_id]
  instance_class             = "db.t3.micro"
  multi_az                   = false
  skip_final_snapshot        = true
}

module "finops_lambda" {
  source = "../../modules/finops-lambda"

  name_prefix        = local.name_prefix
  environment        = var.environment
  eks_cluster_name   = var.enable_eks ? module.eks[0].cluster_name : ""
  eks_nodegroup_name = var.enable_eks ? module.eks[0].nodegroup_name : ""
}
