module "msk-data-stream" {
  source = "../../modules/provisioning/msk-data-stream"
  tags   = { CostCenter = "observability" }

  aws_region         = "eu-west-1"
  vpc_cidr_block     = "10.0.0.0/20"
  subnet_cidr_blocks = ["10.0.0.0/24", "10.0.1.0/24", "10.0.2.0/24"]
}
