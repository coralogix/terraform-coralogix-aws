terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }
}

# Configure the AWS Provider
provider "aws" {
  region = "eu-west-1"
}

module "s3-archive" {
  source = "../../modules/provisioning/s3-archive"
  tags   = { CostCenter = "observability" }

  logs_bucket_name    = "cx-test-logs-archive"
  metrics_bucket_name = "cx-test-metrics-archive"
  aws_region          = "eu-west-1"
}