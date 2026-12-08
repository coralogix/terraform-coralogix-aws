# Local runs of the tags suites require Terraform >= 1.8 for override_during.
mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = { names = ["eu-west-1a", "eu-west-1b", "eu-west-1c"] }
  }
}

mock_provider "random" {}
mock_provider "null" {}

override_resource {
  target          = random_string.unique
  override_during = plan
  values          = { result = "abc123" }
}

run "caller_tags_preserve_resource_identity" {
  command = plan

  variables {
    aws_region = "eu-west-1"
    tags = {
      CostCenter         = "observability"
      Name               = "caller"
      coralogix_resource = "caller"
    }
  }

  assert {
    condition = aws_vpc.vpc.tags == tomap({
      CostCenter         = "observability"
      Name               = "coralogix-msk-endpoint-vpc-abc123"
      coralogix_resource = "coralogix msk vpc"
    })
    error_message = "aws_vpc.vpc must preserve the caller cost center and its resource identity."
  }

  assert {
    condition = alltrue([for resource in aws_subnet.public :
      resource.tags == tomap({
        CostCenter         = "observability"
        Name               = "coralogix-msk-endpoint-public-subnet-abc123"
        coralogix_resource = "coralogix msk subnet"
      })
    ])
    error_message = "aws_subnet.public must preserve the caller cost center and its resource identity."
  }

  assert {
    condition = aws_internet_gateway.igw.tags == tomap({
      CostCenter         = "observability"
      Name               = "caller"
      coralogix_resource = "coralogix msk internet gateway"
    })
    error_message = "aws_internet_gateway.igw must preserve the caller cost center and its resource identity."
  }

  assert {
    condition = alltrue([for resource in aws_route_table.public :
      resource.tags == tomap({
        CostCenter         = "observability"
        Name               = "coralogix-msk-endpoint-public-route-table-abc123"
        coralogix_resource = "coralogix msk route table"
      })
    ])
    error_message = "aws_route_table.public must preserve the caller cost center and its resource identity."
  }

  assert {
    condition = alltrue([for resource in aws_eip.nat :
      resource.tags == tomap({
        CostCenter         = "observability"
        Name               = "caller"
        coralogix_resource = "coralogix msk nat eip"
      })
    ])
    error_message = "aws_eip.nat must preserve the caller cost center and its resource identity."
  }

  assert {
    condition = alltrue([for resource in aws_nat_gateway.nat :
      resource.tags == tomap({
        CostCenter         = "observability"
        Name               = "caller"
        coralogix_resource = "coralogix msk nat gateway"
      })
    ])
    error_message = "aws_nat_gateway.nat must preserve the caller cost center and its resource identity."
  }

  assert {
    condition = aws_security_group.sg.tags == tomap({
      CostCenter         = "observability"
      Name               = "coralogix-msk-endpoint-security-group-abc123"
      coralogix_resource = "coralogix msk security group"
    })
    error_message = "aws_security_group.sg must preserve the caller cost center and its resource identity."
  }

  assert {
    condition = aws_msk_cluster.coralogix-msk-cluster.tags == tomap({
      CostCenter         = "observability"
      Name               = "caller"
      coralogix_resource = "coralogix msk cluster"
    })
    error_message = "aws_msk_cluster.coralogix-msk-cluster must preserve the caller cost center and its resource identity."
  }
}
