# Local runs of the tags suites require Terraform >= 1.8 for override_during.
mock_provider "aws" {
  mock_data "aws_region" {
    defaults = { id = "eu-west-1" }
  }
}

variables {
  aws_region = "eu-west-1"
}

run "logs_only" {
  command = plan

  variables {
    logs_bucket_name = "test-logs-archive"
  }

  assert {
    condition     = aws_s3_bucket.logs_bucket_name[0].tags == tomap({ "aws-apn-id" = "pc:d69qgozzky3nktjixw65qcret" })
    error_message = "Each archive bucket must retain the partner ID and any additional caller tags."
  }
}

run "metrics_only" {
  command = plan

  variables {
    metrics_bucket_name = "test-metrics-archive"
  }

  assert {
    condition     = aws_s3_bucket.metrics_bucket_name[0].tags == tomap({ "aws-apn-id" = "pc:d69qgozzky3nktjixw65qcret" })
    error_message = "Each archive bucket must retain the partner ID and any additional caller tags."
  }
}

run "both_with_caller_tags" {
  command = plan

  variables {
    logs_bucket_name    = "test-logs-archive"
    metrics_bucket_name = "test-metrics-archive"
    tags                = { CostCenter = "observability", aws-apn-id = "caller" }
  }

  assert {
    condition     = aws_s3_bucket.logs_bucket_name[0].tags == tomap({ "aws-apn-id" = "pc:d69qgozzky3nktjixw65qcret", CostCenter = "observability" }) && aws_s3_bucket.metrics_bucket_name[0].tags == tomap({ "aws-apn-id" = "pc:d69qgozzky3nktjixw65qcret", CostCenter = "observability" })
    error_message = "Each archive bucket must retain the partner ID and any additional caller tags."
  }
}
