# var.region sets the AWS provider v6 per-resource "region" argument, so one provider
# configuration can serve shippers in several Regions. When it is null the resources
# inherit the provider's Region, as before.

mock_provider "aws" {
  mock_data "aws_s3_bucket" {
    defaults = {
      arn = "arn:aws:s3:::test-bucket"
    }
  }
}

variables {
  coralogix_region   = "EU1"
  integration_type   = "S3"
  api_key            = "cxtp_test"
  application_name   = "test-app"
  subsystem_name     = "test-sub"
  s3_bucket_name     = "test-bucket"
  enable_dlq         = true
  dlq_s3_bucket      = "test-dlq-bucket"
  notification_email = "ops@example.com"
}

run "region_override_is_applied_to_regional_resources" {
  command = plan

  variables {
    region = "eu-west-1"
  }

  assert {
    condition     = local.default_code_bucket == "coralogix-serverless-repo-eu-west-1"
    error_message = "The Lambda code must be loaded from the code bucket in var.region."
  }

  assert {
    condition     = aws_sqs_queue.DLQ[0].region == "eu-west-1"
    error_message = "The DLQ must be created in var.region."
  }

  assert {
    condition     = alltrue([for t in aws_sns_topic.this : t.region == "eu-west-1"])
    error_message = "The failure-notification topics must be created in var.region."
  }

  assert {
    condition     = alltrue([for c in aws_lambda_function_event_invoke_config.invoke_on_failure : c.region == "eu-west-1"])
    error_message = "The Lambda invoke configs must be created in var.region."
  }
}

run "default_region_is_left_to_the_provider" {
  command = plan

  override_data {
    target = data.aws_region.this
    values = { region = "us-east-1" }
  }

  assert {
    condition     = local.default_code_bucket == "coralogix-serverless-repo-us-east-1"
    error_message = "With region unset, the Lambda code must come from the provider's Region."
  }
}
