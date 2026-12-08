locals {
  # Artifact keys spell it "x86-64"; var.cpu_arch is "x86_64".
  artifact_arch = var.cpu_arch == "arm64" ? "arm64" : "x86-64"

  # The artifact the Lambda will load. Published keys spell the architecture "x86-64"
  # while cpu_arch is "x86_64", and the unversioned arm64 artifact carries no
  # architecture at all, so this is built from artifact_arch rather than interpolating
  # cpu_arch -- the x86 branch used to do that on top of a name that already contained
  # it, producing coralogix-aws-shipper-x86-64-x86_64-<version>.zip.
  #
  # Shared with null_resource.s3_bucket_copy so the
  # object staged into a custom bucket is exactly the one read back out of it: the copy
  # used to upload the unversioned name unconditionally, so pinning source_code_version
  # alongside custom_s3_bucket left the Lambda pointing at a key that was never staged.
  #
  # GovCloud loads from the distribution buckets (coralogix-public-artifacts-<region>),
  # which hold every release from 1.4.23 on under versioned keys only: they are write-once,
  # so there is no unversioned "latest" key to track. An unpinned GovCloud deployment
  # therefore gets govcloud_default_version, the release template-govcloud.yaml deploys.
  # Bump it together with that template.
  govcloud_default_version = "1.5.2"
  artifact_version         = var.source_code_version != "" ? var.source_code_version : (local.artifact_source_is_govcloud ? local.govcloud_default_version : "")
  artifact_key = local.artifact_version != "" ? "coralogix-aws-shipper-${local.artifact_arch}-${local.artifact_version}.zip" : (
    var.cpu_arch == "arm64" ? "coralogix-aws-shipper.zip" : "coralogix-aws-shipper-${local.artifact_arch}.zip"
  )

  # Where a custom bucket is stocked from. GovCloud is a separate partition with its own
  # artifacts, and since shipper 1.4.23 its binary is a different build: it pins the
  # NIST-validated AWS-LC FIPS v3 module, where the commercial build moved to v4, which
  # NIST has not validated. Copying the commercial zip into a GovCloud bucket therefore
  # deploys the unvalidated module to a FedRAMP workload.
  #
  # ap-east-1 is the commercial source this module has used since #144 (March 2024) and
  # stays as it is. GovCloud stages from the distribution bucket in us-gov-west-1.
  artifact_source_is_govcloud = data.aws_partition.current.partition == "aws-us-gov"
  artifact_source_region      = local.artifact_source_is_govcloud ? "us-gov-west-1" : "ap-east-1"
  artifact_source_bucket      = local.artifact_source_is_govcloud ? "coralogix-public-artifacts-us-gov-west-1" : "coralogix-serverless-repo-ap-east-1"

  # Where the Lambda loads its code from when custom_s3_bucket is not set.
  default_code_bucket = local.artifact_source_is_govcloud ? "coralogix-public-artifacts-${data.aws_region.this.region}" : "coralogix-serverless-repo-${data.aws_region.this.region}"

  # Empty string rather than null on a bucket without versioning, which aws_lambda_function
  # rejects, so normalise it back to null: the Lambda then tracks bucket and key alone,
  # exactly as it did before.
  staged_artifact_version = try(
    data.aws_s3_object.staged_artifact[0].version_id == "" ? null : data.aws_s3_object.staged_artifact[0].version_id,
    null
  )

  s3_suffix_map = {
    CloudTrail = ".json.gz"
    VpcFlow    = ".log.gz"
  }

  sns_enable = var.sns_topic_name != null ? true : false

  log_groups = {
    for group in var.log_groups : group =>
    length(group) > 100 ? "${substr(replace(group, "/", "_"), 0, 95)}_${substr(sha256(group), 0, 4)}" : replace(group, "/", "_")
  }

  log_group_prefix = var.log_group_prefix != null ? {
    # Need to convert the log group prefix to a map so we could use it in the for_each in CloudWatch file
    for group in var.log_group_prefix : group =>
    group
  } : {}

  api_key_is_arn = replace(nonsensitive(var.api_key), ":", "") != nonsensitive(var.api_key) ? true : false

  sensitive_integration_info = var.integration_info == null ? {
    integration = {
      s3_bucket_name                   = var.s3_bucket_name
      application_name                 = var.application_name
      subsystem_name                   = var.subsystem_name
      integration_type                 = var.integration_type
      s3_key_prefix                    = var.s3_key_prefix
      s3_key_suffix                    = var.s3_key_suffix
      newline_pattern                  = var.newline_pattern
      blocking_pattern                 = var.blocking_pattern
      lambda_name                      = var.lambda_name
      lambda_log_retention             = var.lambda_log_retention
      api_key                          = var.api_key
      store_api_key_in_secrets_manager = var.store_api_key_in_secrets_manager
    }
    } : var.api_key == "" ? var.integration_info : {
    for k, v in var.integration_info : k => {
      s3_bucket_name                   = v.s3_bucket_name
      s3_key_prefix                    = v.s3_key_prefix
      s3_key_suffix                    = v.s3_key_suffix
      application_name                 = v.application_name
      subsystem_name                   = v.subsystem_name
      integration_type                 = v.integration_type
      lambda_name                      = v.lambda_name
      newline_pattern                  = v.newline_pattern
      blocking_pattern                 = v.blocking_pattern
      lambda_log_retention             = v.lambda_log_retention
      api_key                          = v.api_key != null ? v.api_key : var.api_key
      store_api_key_in_secrets_manager = v.store_api_key_in_secrets_manager
    }
  }
  integration_info = try(nonsensitive(local.sensitive_integration_info), local.sensitive_integration_info)

  is_s3_integration  = var.integration_type == "S3Csv" || var.integration_type == "CloudFront" || var.integration_type == "S3" || var.integration_type == "CloudTrail" || var.integration_type == "VpcFlow" ? true : false
  is_sns_integration = local.sns_enable && (var.integration_type == "S3" || var.integration_type == "Sns" || var.integration_type == "CloudTrail") ? true : false
  is_sqs_integration = var.sqs_name != null && (var.integration_type == "S3" || var.integration_type == "CloudTrail" || var.integration_type == "Sqs") ? true : false

  arn_prefix      = "arn:${data.aws_partition.current.partition}"
  s3_bucket_names = var.s3_bucket_name != null ? toset(split(",", var.s3_bucket_name)) : toset([])

  # Whether the module should create its own IAM role.
  # The create_execution_role flag lets callers short-circuit the &&
  # chain so count stays known at plan time even when execution_role_arn
  # is computed from another resource (unknown until apply).
  effective_create_role = var.create_execution_role && var.execution_role_arn == null && var.execution_role_name == null

  # Precedence: execution_role_arn > execution_role_name > module-created role
  lambda_role_arn = var.execution_role_arn != null ? var.execution_role_arn : (
    var.execution_role_name != null ? data.aws_iam_role.LambdaExecutionRole[0].arn : aws_iam_role.lambda_role[0].arn
  )

  lambda_role_name = var.execution_role_arn != null ? element(split("/", var.execution_role_arn), length(split("/", var.execution_role_arn)) - 1) : (
    var.execution_role_name != null ? data.aws_iam_role.LambdaExecutionRole[0].name : aws_iam_role.lambda_role[0].name
  )

  # Firehose (metrics) delivery role. Callers can bring their own role via
  # firehose_role_arn; otherwise the module creates one when telemetry_mode is
  # metrics. create_firehose_role lets callers short-circuit creation.
  effective_create_firehose_role = var.telemetry_mode == "metrics" && var.create_firehose_role && var.firehose_role_arn == null

  firehose_metrics_role_arn = var.firehose_role_arn != null ? var.firehose_role_arn : (
    local.effective_create_firehose_role ? aws_iam_role.s3_firehose_metrics_role[0].arn : null
  )

  # Parse Starlark S3 script bucket when using s3:// format
  starlark_s3_bucket = startswith(var.starlark_script, "s3://") ? regex("^s3://([^/]+)", var.starlark_script)[0] : null

  # Log export routes (parity with coralogix-aws-shipper CloudFormation conditions)
  use_coralogix_rest_logs = var.telemetry_mode == "logs" && var.log_export_protocol == "coralogix_rest"
  use_otlp_grpc_logs      = var.telemetry_mode == "logs" && var.log_export_protocol == "otlp_grpc"
  use_collector_otlp_logs = local.use_otlp_grpc_logs && var.otlp_endpoint != ""
  use_coralogix_otlp_logs = local.use_otlp_grpc_logs && var.otlp_endpoint == ""
  # Traces reads span records from the aws/spans log group only. Every other event
  # source is gated on this, so a trigger cannot be attached by setting its own
  # variable - see the guardrails in main.tf.
  is_traces = var.telemetry_mode == "traces"
  # x.y.z as a single comparable number, or null when unpinned or unparseable. The 1000
  # multipliers keep 1.4.100 above 1.5.0 from colliding.
  source_code_version_number = var.source_code_version == "" ? null : try(
    tonumber(split(".", var.source_code_version)[0]) * 1000000 +
    tonumber(split(".", var.source_code_version)[1]) * 1000 +
    tonumber(split(".", var.source_code_version)[2]),
    null
  )
  use_collector_otlp_traces     = var.telemetry_mode == "traces" && var.otlp_endpoint != ""
  use_coralogix_otlp_traces     = var.telemetry_mode == "traces" && var.otlp_endpoint == ""
  needs_coralogix_api_key       = var.telemetry_mode == "metrics" || local.use_coralogix_rest_logs || local.use_coralogix_otlp_logs || local.use_coralogix_otlp_traces
  needs_coralogix_rest_endpoint = var.telemetry_mode == "metrics" || local.use_coralogix_rest_logs
  # Only the Collector route reads OTLP_HEADERS; the direct routes ignore it, so it is
  # neither sent nor version-gated there.
  use_collector_otlp = local.use_collector_otlp_logs || local.use_collector_otlp_traces
  sends_otlp_headers = local.use_collector_otlp && var.otlp_headers != ""
  otlp_headers_env   = local.sends_otlp_headers ? var.otlp_headers : null
}
