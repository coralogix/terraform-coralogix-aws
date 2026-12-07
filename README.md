# AWS Coralogix Terraform modules

Coralogix provides multiple Terraform modules that allows you to send your metrics and logs from AWS to your coralogix account using AWS lambda

## Integrations
Coralogix provides the following integration:

### coralogix-aws-shipper
AWS Lambda function used to send logs from different AWS services like S3/Kinesis/CloudWatch/etc - [coralogix-aws-shipper](https://github.com/coralogix/terraform-coralogix-aws/tree/master/examples/coralogix-aws-shipper)


### ecs-ec2:
The Coralogix OpenTelemetry Agent for ECS-EC2 Terraform module deploys the Coralogix Distribution for Open Telemetry ("CDOT") Collector Agent as a Daemon ECS service on each EC2 container instance - [ecs-ec2](https://github.com/coralogix/terraform-coralogix-aws/tree/master/examples/ecs-ec2)

### firehose-logs:
Firehose Logs module is designed to support AWS Firehose Logs integration with Coralogix - [firehose-logs](https://github.com/coralogix/terraform-coralogix-aws/tree/master/examples/firehose-logs)

### firehose-metrics:
Firehose Metrics module is designed to support AWS Firehose Metrics integration with Coralogix. Leveraging AWS CloudWatch Metrics Stream - [firehose-metrics](https://github.com/coralogix/terraform-coralogix-aws/tree/master/examples/firehose-metrics) 

### resource-metadata:
Send metadata from your AWS account to coralogix - [resource-metadata](https://github.com/coralogix/terraform-coralogix-aws/tree/master/examples/resource-metadata)

### resource-metadata-sqs:
Send metadata from your AWS account to Coralogix. This is an extended version of the [resource-metadata](https://github.com/coralogix/terraform-coralogix-aws/tree/master/examples/resource-metadata) module that uses SQS to make the metadata generation process asynchronous, allowing it to handle a large number of resources. This module is recommended for environments with more than 5,000 Lambda functions (or EC2 instances) in the target AWS region - [resource-metadata-sqs](https://github.com/coralogix/terraform-coralogix-aws/tree/master/examples/resource-metadata-sqs)

### eventbridge
Send aws events to your coralogix account - [eventbridge](https://github.com/coralogix/terraform-coralogix-aws/tree/master/examples/eventbridge)


# provisioning

### s3-archive
Create s3 archives for coralogix logs and metrics - [s3-archive](https://github.com/coralogix/terraform-coralogix-aws/tree/master/examples/s3-archive)

## Tagging

The modules assume you manage tags with the `default_tags` block of the AWS provider you pass in. Provider `default_tags` apply to every taggable resource in every module, so set organization-wide tags there. Some modules also take a tags input, in one of two shapes:

| Convention | Modules |
|------------|---------|
| Optional `tags` map | coralogix-aws-shipper, ecs-ec2, ecs-ec2-windows, ecs-ec2-tail-sampling, resource-metadata, resource-metadata-sqs |
| `user_supplied_tags` plus `override_default_tags` | firehose-logs, firehose-metrics |
| No tags input | cloudwatch-metrics-iam-role, eventbridge, lambda-manager, lambda-secretLayer, provisioning/msk-data-stream, provisioning/s3-archive |

The provisioning/* modules are examples of supporting infrastructure for an integration (an MSK cluster and its network, S3 archive buckets), not integrations themselves.

- A `tags` input does not always reach every resource. In coralogix-aws-shipper, resource-metadata, and resource-metadata-sqs it covers a fixed set of resources, such as the Lambda functions, their log groups, and the failure SNS topic. Each module's README lists what it covers.
- In the firehose modules, `override_default_tags` controls the module's own tags (`terraform-module`, `terraform-module-version`, `managed-by`, `custom_endpoint`). It does not affect provider `default_tags`.
- Tags set on a resource win over provider `default_tags` when keys collide, so a key a module hardcodes on a resource cannot be set through `default_tags` on that resource. Some modules do this. The following are examples of the pattern, not a complete list; each module's README notes its own:
  - provisioning/s3-archive sets `aws-apn-id` on its S3 buckets.
  - provisioning/msk-data-stream sets `coralogix_resource`, and on some resources `Name`.
  - coralogix-aws-shipper sets `Environment = "production"` (and `Application`) on the Firehose log group it creates in metrics mode, and `Name` on the EventBridge rule it creates for the EcrScan integration.
  - firehose-logs and firehose-metrics set `Name` on the backup bucket they create, and firehose-logs sets `LogDeliveryEnabled` on its delivery stream.
- eventbridge defines `terraform-module`, `terraform-module-version`, and `managed-by` tags in its locals, but does not currently apply them to any resource.
- lambda-secretLayer creates only a Lambda layer version, which AWS cannot tag.
- lambda-manager tags the log groups it manages at runtime. See its README for how that interacts with log groups you manage in Terraform.

## Authors

Module is maintained by [Coralogix](https://github.com/coralogix).

## License

Apache 2 Licensed. See [LICENSE](https://github.com/coralogix/terraform-coralogix-aws/tree/master/LICENSE) for full details.
