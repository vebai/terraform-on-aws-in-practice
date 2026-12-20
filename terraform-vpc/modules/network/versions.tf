# Specify compatible Terraform/provider versions; init resolves the provider dependency.
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }
}
