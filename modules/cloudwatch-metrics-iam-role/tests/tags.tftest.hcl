# Local runs of the tags suites require Terraform >= 1.8 for override_during.
mock_provider "aws" {}

variables {
  coralogix_company_id = "12345"
  external_id_secret   = "test-secret"
}

run "omitted_tags" {
  command = plan

  assert {
    condition     = aws_iam_role.this.tags == var.tags
    error_message = "aws_iam_role.this should have exactly the caller tags."
  }
}

run "caller_tags" {
  command = plan

  variables {
    tags = { CostCenter = "observability" }
  }

  assert {
    condition     = aws_iam_role.this.tags == var.tags
    error_message = "aws_iam_role.this should have exactly the caller tags."
  }
}
