# AWS configuration
variable "region" {
  description = "AWS Region where the shipper resources are created and where the resources it reads (log groups, buckets, topics, queues, streams) live. Defaults to the Region of the AWS provider configuration. Requires AWS provider v6 or later."
  type        = string
  default     = null
}

# Coralogix configuration
variable "coralogix_region" {
  description = "The Coralogix location region, possible options are [EU1, EU2, AP1, AP2, AP3, US1, US2, US3]"
  type        = string
  validation {
    condition     = contains(["EU1", "EU2", "AP1", "AP2", "AP3", "US1", "US2", "US3", "Custom"], var.coralogix_region)
    error_message = "The coralogix region must be one of these values: [EU1, EU2, AP1, AP2, AP3, US1, US2, US3, Custom]."
  }
}

variable "custom_domain" {
  description = "Your Custom domain for the Coralogix account."
  type        = string
  default     = ""
  # Compared against "" when choosing between the custom and regional domain; a null
  # would select the custom branch and assign null.
  nullable = false
}

variable "api_key" {
  description = "Your Coralogix Send Your Data - API Key which is used to validate your authenticity, This value can be a Coralogix API Key or an AWS Secret Manager ARN that holds the API Key"
  type        = string
  sensitive   = true
  default     = ""
}

variable "application_name" {
  description = "The name of your application"
  type        = string
  default     = null
}

variable "subsystem_name" {
  description = "The subsystem name of your application"
  type        = string
  default     = null
}

# Integration S3/CloudTrail/VpcFlow/S3Csv configuration

variable "newline_pattern" {
  description = "The pattern for lines splitting"
  type        = string
  default     = null
}

variable "blocking_pattern" {
  description = "The pattern for lines blocking"
  type        = string
  default     = ""
}

variable "sampling_rate" {
  description = "Send messages with specific rate"
  type        = number
  default     = 1
}

variable "starlark_script" {
  description = "Starlark transformation script. Accepts raw script content (use heredoc), S3 path (s3://bucket/key), HTTP/HTTPS URL, base64-encoded script, or use file() for local files. Must define a transform(event) function. Leave empty to disable. For the Starlark language specification, see https://github.com/bazelbuild/starlark/blob/master/spec.md"
  type        = string
  default     = ""
}

variable "starlark_transform_after_metadata" {
  description = "When true, run the Starlark transformation after configured log metadata is attached instead of on the raw log first. Requires shipper 1.4.19 or newer; the default false preserves the pre-1.4.19 behavior. Logs are rebatched after the transform either way."
  type        = bool
  default     = false
  nullable    = false
}

variable "s3_bucket_name" {
  description = "The name of the S3 bucket to watch, this accepts also a comma separated list of bucket names."
  type        = string
  default     = null
}

variable "s3_key_prefix" {
  description = "The AWS S3 path prefix to watch. This value is ignored when the SNSTopicArn parameter is provided."
  type        = string
  default     = null
}

variable "s3_key_suffix" {
  description = "The AWS S3 path suffix to watch. This value is ignored when the SNSTopicArn parameter is provided."
  type        = string
  default     = null
}

variable "s3_bucket_kms_arn" {
  description = "The AWS ARN of the KMS key used to encrypt/decrypt objects in the specified S3 bucket. If provided, the Lambda policy will include permissions to decrypt using this key."
  type        = string
  default     = null
}

variable "s3_notification" {
  description = "Controls whether an aws_s3_bucket_notification resource should be created to send S3 events to the application-specific Lambda functions. Set to false to disable the notification."
  type        = bool
  default     = true
}

variable "cs_delimiter" {
  type        = string
  description = "The delimiter used in the CSV file to process This value is applied when the S3Csv integration type is selected"
  default     = ","
}

variable "custom_csv_header" {
  type        = string
  description = "List separated by cs delimiter of a new headers for your csv, the variable must be with the same delimiter as the cs_delimiter, for example if the cs_delimiter is \";\" then the value of the variable should be name;country;age so the new headers will be name, country, age"
  default     = null
}

variable "integration_info" {
  description = "Values of s3 integraion in case that you want to deploy more than one integration"
  type = map(object({
    s3_bucket_name                   = optional(string)
    s3_key_prefix                    = optional(string)
    s3_key_suffix                    = optional(string)
    application_name                 = string
    subsystem_name                   = string
    integration_type                 = string
    lambda_name                      = optional(string)
    newline_pattern                  = optional(string)
    blocking_pattern                 = optional(string)
    lambda_log_retention             = optional(number)
    api_key                          = optional(string)
    store_api_key_in_secrets_manager = optional(bool)
  }))
  default = null
}

# cloudwatch variables

variable "log_groups" {
  description = "The names of the CloudWatch log groups to watch"
  type        = list(string)
  default     = []
}

variable "log_group_prefix" {
  description = "Prefix of the CloudWatch log groups that will trigger the lambda"
  type        = list(string)
  default     = null
}

variable "log_group_filter_pattern" {
  description = "The filter pattern to use for the CloudWatch log subscription filter. Use this to filter which logs are sent to Coralogix. An empty string matches all log events."
  type        = string
  default     = ""
}

variable "log_stream_filter" {
  description = "A regex pattern to filter CloudWatch log streams by name. Only events from log streams matching this pattern will be shipped. Leave empty to ship all streams. Example: '^main/' to only ship logs from streams starting with 'main/'."
  type        = string
  default     = ""
}

# kinesis variables

variable "kinesis_stream_name" {
  description = "The name of Kinesis stream to subscribe to retrieving messages"
  type        = string
  default     = null
}

variable "kinesis_server_side_encryption" {
  description = "Server side encryption configuration"
  type = object({
    enabled  = bool
    key_type = optional(string)
    key_arn  = optional(string)
  })
  default = {
    enabled  = false
    key_type = "AWS_OWNED_CMK"
  }

  validation {
    condition     = contains(["AWS_OWNED_CMK", "CUSTOMER_MANAGED_CMK"], var.kinesis_server_side_encryption.key_type)
    error_message = "Valid values for key_type are AWS_OWNED_CMK and CUSTOMER_MANAGED_CMK."
  }
}

# MSK variables

variable "msk_cluster_arn" {
  description = "The ARN of the MSK cluster to subscribe to retrieving messages"
  type        = string
  default     = null
}

variable "msk_topic_name" {
  description = "List of names of the Kafka topic used to store records in your Kafka cluster ( [\"topic1\", \"topic2\",])"
  type        = list(any)
  default     = null
}

# Kafka variables

variable "kafka_brokers" {
  description = "Comma Delimited List of Kafka broker to connect to"
  type        = string
  default     = null
}

variable "kafka_topic" {
  description = "The name of the Kafka topic used to store records in your Kafka cluster"
  type        = string
  default     = null
}

variable "kafka_subnets_ids" {
  description = "List of Kafka subnets to use when connecting to Kafka"
  type        = list(string)
  default     = null
}

variable "kafka_security_groups" {
  description = "List of Kafka security groups to use when connecting to Kafka"
  type        = list(string)
  default     = null
}

# sqs variables

variable "sqs_name" {
  description = "The name of the SQS that you want watch"
  type        = string
  default     = null
}

# sns variables

variable "sns_topic_name" {
  description = "The name of your SNS topic"
  type        = string
  default     = null
}

variable "sns_topic_filter" {
  description = "Map of filters to add to the SNS topic lambda subscription"
  type        = map(any)
  default     = null
}

variable "sns_topic_filter_policy_scope" {
  description = "The scope of the filter policy for the SNS topic Lambda subscription, could be MessageAttributes or MessageBody"
  type        = string
  default     = null
}

variable "create_sns_topic_policy" {
  description = "Whether to create and manage the SNS topic policy. Set to false if you want to manage the policy yourself and preserve existing permissions. See README for required permissions when using custom policy."
  type        = bool
  default     = true
}

variable "create_sqs_queue_policy" {
  description = "Whether to create and manage the SQS queue policy. Set to false if you want to manage the policy yourself and preserve existing permissions. See README for required permissions when using custom policy."
  type        = bool
  default     = true
}

# vpc variables

variable "subnet_ids" {
  description = "ID of Subnet into which to deploy the integration"
  type        = list(string)
  default     = null
}

variable "security_group_ids" {
  description = "ID of the SecurityGroup into which to deploy the integration"
  type        = list(string)
  default     = null
}

variable "create_endpoint" {
  description = "Create a VPC endpoint for the lambda function to allow if access to the secret"
  type        = bool
  default     = false
}

# DLQ configuration

variable "enable_dlq" {
  description = "Enable Dead Letter Queue for the Lambda function"
  type        = bool
  default     = false
}

variable "dlq_retry_limit" {
  description = "The maximum number of times to retry the function execution in case of failure"
  type        = number
  default     = 3
}

variable "dlq_retry_delay" {
  description = "The delay in seconds between retries"
  type        = number
  default     = 900
}

variable "dlq_s3_bucket" {
  description = "The S3 bucket to store the DLQ failed messages after retry limit is reached"
  type        = string
  default     = null
}

# Lambda configuration

variable "memory_size" {
  description = "Lambda function memory limit"
  type        = number
  default     = 1024
}

variable "timeout" {
  description = "Lambda function timeout limit"
  type        = number
  default     = 300
}

variable "runtime" {
  description = "Lambda function runtime"
  type        = string
  default     = "provided.al2023"
  validation {
    condition     = contains(["provided.al2023", "provided.al2"], var.runtime)
    error_message = "The supported runtime are: [provided.al2023, provided.al2]."
  }
}

variable "cpu_arch" {
  description = "Lambda function CPU architecture"
  type        = string
  default     = "arm64"
  validation {
    condition     = contains(["arm64", "x86_64"], var.cpu_arch)
    error_message = "The CPU architecture must be one of these values: [arm64, x86_64]."
  }
}

variable "source_code_version" {
  description = "The source code for the shipper lambda version, the varible need to be in the formate of x.x.x and is only suppordet since version 1.0.8"
  type        = string
  default     = ""
  # Compared against "" when building the artifact key, so a null would produce the
  # literal "null" in the object name.
  nullable = false
}

# Integration Generic Config (Optional)

variable "notification_email" {
  description = "Failure notification email address"
  type        = string
  default     = null
}

variable "sns_kms_key_arn" {
  description = "Optional KMS key ARN (not an alias) to encrypt the Lambda failure-notification SNS topic. Leave null for no encryption. The key policy must allow sns.amazonaws.com and the Lambda execution role to use kms:Decrypt and kms:GenerateDataKey*."
  type        = string
  default     = null

  validation {
    condition     = var.sns_kms_key_arn == null || can(regex("^arn:[^:]+:kms:[^:]+:[0-9]{12}:key/", var.sns_kms_key_arn))
    error_message = "sns_kms_key_arn must be a KMS key ARN (arn:...:kms:...:key/...), not an alias."
  }
}

variable "tags" {
  description = "A map of tags to add to all resources"
  type        = map(string)
  default     = {}
}

variable "custom_s3_bucket" {
  description = "The name of the s3 bucket to save the lambda zip code in"
  type        = string
  default     = ""
}

variable "govcloud_deployment" {
  description = "Enable if you deploy the integration in govcloud"
  type        = bool
  default     = false
}

variable "enable_aws_fips" {
  description = "Controls the ENABLE_AWS_FIPS environment variable on the shipper Lambda, which switches the AWS SDK HTTP client to the AWS-LC FIPS-validated TLS provider. When govcloud_deployment is true, this defaults to true (FIPS 140-3 enabled). Set to false to explicitly disable. Has no effect when govcloud_deployment is false."
  type        = bool
  default     = null
}

variable "aws_use_fips_endpoint" {
  description = "Controls the AWS_USE_FIPS_ENDPOINT environment variable on the shipper Lambda, routing AWS SDK calls to FIPS service endpoints. When govcloud_deployment is true, this defaults to true. Set to false to explicitly disable. Has no effect when govcloud_deployment is false."
  type        = bool
  default     = null
}

variable "lambda_name" {
  type        = string
  description = "The name of the lambda function"
  default     = null
}

variable "log_level" {
  type        = string
  description = "Log level for the Lambda function. Can be one of: INFO, WARN, ERROR, DEBUG"
  default     = "WARN"
  validation {
    condition     = contains(["INFO", "ERROR", "WARN", "DEBUG"], var.log_level)
    error_message = "The log leavel must be one of these values: [DEBUG, WARN, ERROR, INFO]."
  }
}

variable "lambda_log_retention" {
  description = "CloudWatch log retention days for logs generated by the Lambda function"
  type        = number
  default     = 5
}

variable "integration_type" {
  description = "the aws service that send the data to the s3"
  type        = string
  validation {
    condition     = contains(["CloudWatch", "CloudTrail", "VpcFlow", "S3", "S3Csv", "Sns", "Sqs", "Kinesis", "CloudFront", "MSK", "Kafka", "EcrScan", ""], var.integration_type)
    error_message = "The integration type must be: [CloudWatch, CloudTrail, VpcFlow, S3, S3Csv, Sns, Sqs, Kinesis, CloudFront, MSK, Kafka, EcrScan]."
  }
  default = "S3"
}

variable "store_api_key_in_secrets_manager" {
  description = "Store the API key in AWS Secrets Manager. ApiKeys are stored in secret manager \nby default. If this option is set to false, the ApiKey will appear in plain text as an \n environment variable in the lambda function console."
  type        = bool
  default     = true
}

variable "add_metadata" {
  description = "Add metadata to the log message. Expect comma-separated values. Options for S3 are bucket_name,key_name. For CloudWatch stream_name"
  default     = null
  type        = string
}

variable "custom_metadata" {
  default     = null
  description = "Add custom metadata to the log message. Expects comma separated values. Options are key1=value1,key2=value2 "
  type        = string
}

variable "lambda_assume_role_arn" {
  default     = null
  description = "The ARN of the role that the lambda function will assume."
  type        = string
}

variable "execution_role_arn" {
  default     = null
  description = "(Optional) The ARN of a user-defined IAM role to use as the execution role for the Lambda function. When provided, this avoids data source lookups and preserves Terraform's dependency graph. Recommended over execution_role_name when the role is created in the same configuration."
  type        = string
}

variable "execution_role_name" {
  default     = null
  description = "(Deprecated) The name of a user-defined role that will be used as the execution role for the Lambda function. Use execution_role_arn instead to avoid dependency chain issues. This variable is deprecated and will be removed in a future version."
  type        = string
}

variable "create_execution_role" {
  description = "Whether the module should create its own IAM role for the Lambda function. Automatically set to false when execution_role_arn or execution_role_name is provided."
  type        = bool
  default     = true
}

variable "reserved_concurrent_executions" {
  default     = null
  description = "The number of concurrent executions that are reserved for this function, leave as default to use unreserved account concurrency"
  type        = number
}

# firehose metrics varialbe
variable "telemetry_mode" {
  description = "The telemetry mode for the shipper, i.e logs, metrics or traces. Use traces to ship AWS Transaction Search spans from the aws/spans CloudWatch log group."
  type        = string
  default     = "logs"
  validation {
    condition     = contains(["logs", "metrics", "traces"], var.telemetry_mode)
    error_message = "The telemetry_mode must be one of these values: [logs, metrics, traces]."
  }
}

variable "log_export_protocol" {
  description = "Log delivery protocol when telemetry_mode is logs: coralogix_rest (default) or otlp_grpc. Ignored for metrics."
  type        = string
  default     = "coralogix_rest"
  validation {
    condition     = contains(["coralogix_rest", "otlp_grpc"], var.log_export_protocol)
    error_message = "log_export_protocol must be one of: [coralogix_rest, otlp_grpc]."
  }
}

variable "otlp_endpoint" {
  description = "Optional Collector http:// or https:// origin for otlp_grpc. Empty selects direct Coralogix OTLP (uses coralogix_region/custom_domain + api_key). Non-empty selects unauthenticated Collector delivery."
  type        = string
  default     = ""
  # Every route decision compares this against "", so a null would read as a configured
  # Collector and leave the lambda with neither an endpoint nor a domain.
  nullable = false
}

variable "otlp_headers" {
  description = "Optional semicolon-separated key=value pairs sent as gRPC metadata on every export to otlp_endpoint, e.g. x-api-key=value;tenant=name. Collector route only; ignored by the direct Coralogix routes. Requires shipper 1.5.0 or later. Keys must be lowercase a-z, 0-9, '_', '.', '-' and values printable ASCII; the shipper rejects anything else at startup."
  type        = string
  default     = ""
  sensitive   = true
  nullable    = false
}

variable "disable_log_severity_detection" {
  description = "Disable keyword-based severity detection for logs. When true, logs use protocol-level Info severity without modifying the original log body. Ignored for metrics."
  type        = bool
  default     = false
}

variable "batch_metrics" {
  description = "Enable batching of OpenTelemetry metric messages when telemetry_mode is set to metrics."
  type        = bool
  default     = false
}

variable "metrics_batch_max_size" {
  description = "Maximum size in megabytes for the aggregated encoded protobuf payload before it is flushed and sent. Applies only when batch_metrics is true."
  type        = number
  default     = 4
  validation {
    condition     = var.metrics_batch_max_size > 0
    error_message = "metrics_batch_max_size must be greater than 0."
  }
}

variable "include_metric_stream_filter" {
  description = "List of inclusive metric filters. If you specify this parameter, the stream sends only the conditional metric names from the metric namespaces that you specify here. Leave empty to send all metrics"
  type = list(object({
    namespace    = string
    metric_names = list(string)
    })
  )
  default = []
}

variable "metrics_tag_enrichment_enabled" {
  description = "When telemetry_mode is metrics, call the AWS Resource Groups Tagging API to attach resource tags to streamed CloudWatch metrics. When true, the Lambda execution policy includes the required IAM actions. Set false if the function cannot reach the tagging API (for example from a restrictive VPC)."
  type        = bool
  default     = false
}

variable "metrics_continue_on_resource_failure" {
  description = "When telemetry_mode is metrics, if true, tagging or resource-discovery errors cause the shipper to skip AWS tags for affected data and still deliver metrics. If false, the invocation fails instead."
  type        = bool
  default     = true
}

variable "metrics_file_cache_enabled" {
  description = "When telemetry_mode is metrics, persist a per-namespace cache of discovered resources under metrics_file_cache_path on the Lambda filesystem between invocations to reduce GetResources traffic."
  type        = bool
  default     = true
}

variable "metrics_file_cache_path" {
  description = "Directory for metrics tag-enrichment resource cache files (typically Lambda ephemeral storage, e.g. /tmp)."
  type        = string
  default     = "/tmp"
}

variable "metrics_file_cache_expiration" {
  description = "Maximum age of metrics resource cache files before refresh. Go-style duration (e.g. 1h, 30m), matching the shipper's ParseDuration."
  type        = string
  default     = "1h"
}

variable "tracing_mode" {
  description = "X-Ray tracing mode for the Lambda function. Valid values: PassThrough, Active. Defaults to null (no explicit tracing config, AWS default applies)."
  type        = string
  default     = null
  validation {
    condition     = var.tracing_mode == null ? true : contains(["PassThrough", "Active"], var.tracing_mode)
    error_message = "Valid values for tracing_mode are: [PassThrough, Active]."
  }
}

variable "firehose_role_arn" {
  description = "(Optional) ARN of a user-defined IAM role for the metrics Firehose delivery stream to assume. When provided, the module does not create its own Firehose role. Only relevant when telemetry_mode is metrics."
  type        = string
  default     = null
}

variable "create_firehose_role" {
  description = "Whether the module should create its own IAM role for the metrics Firehose delivery stream. Set to false and provide firehose_role_arn to bring your own role. Only relevant when telemetry_mode is metrics."
  type        = bool
  default     = true
}
