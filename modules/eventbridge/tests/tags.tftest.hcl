# Local runs of the tags suites require Terraform >= 1.8 for override_during.
mock_provider "aws" {}

variables {
  eventbridge_stream = "default"
  role_name          = "eventbridge-test"
  coralogix_region   = "EU1"
  private_key        = "test-key"
}

run "omitted_tags" {
  command = plan

  assert {
    condition     = aws_iam_role.eventbridge_role.tags == var.tags
    error_message = "aws_iam_role.eventbridge_role should have exactly the caller tags."
  }

  assert {
    condition     = aws_iam_policy.eventbridge_policy.tags == var.tags
    error_message = "aws_iam_policy.eventbridge_policy should have exactly the caller tags."
  }

  assert {
    condition     = aws_cloudwatch_event_rule.eventbridge_rule.tags == var.tags
    error_message = "aws_cloudwatch_event_rule.eventbridge_rule should have exactly the caller tags."
  }
}

run "caller_tags" {
  command = plan

  variables {
    tags = { CostCenter = "observability" }
  }

  assert {
    condition     = aws_iam_role.eventbridge_role.tags == var.tags
    error_message = "aws_iam_role.eventbridge_role should have exactly the caller tags."
  }

  assert {
    condition     = aws_iam_policy.eventbridge_policy.tags == var.tags
    error_message = "aws_iam_policy.eventbridge_policy should have exactly the caller tags."
  }

  assert {
    condition     = aws_cloudwatch_event_rule.eventbridge_rule.tags == var.tags
    error_message = "aws_cloudwatch_event_rule.eventbridge_rule should have exactly the caller tags."
  }
}
