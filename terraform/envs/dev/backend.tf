terraform {
  required_version = ">= 1.10.0"

  backend "s3" {
    bucket       = "cloud-platform-tfstate-tech-2026" # Khop ten bucket o bootstrap
    key          = "envs/dev/terraform.tfstate"       # State tach biet hoan toan voi prod
    region       = "ap-southeast-1"
    encrypt      = true
    use_lockfile = true # S3 Native State Locking (Terraform >= 1.10)
  }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.80"
    }
  }
}
