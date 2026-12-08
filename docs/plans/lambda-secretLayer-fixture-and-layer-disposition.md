# S3 fixture and Secrets Manager layer disposition

**Decision for the owner.** Keep the dead S3 block out of PR #361. S3 log shipping is supported, and its fixture already exists. The legacy layer is obsolete for the Rust shipper. Keep the layer publisher available to metadata users while its remaining consumers are assessed. Handle deprecation and eventual removal in a separate PR and release sequence.

## What the fixture would prove

The unified shipper defaults to `integration_type = "S3"`, configures the bucket notification, and runs a Rust `bootstrap` on `provided.al2023` or `provided.al2`. The existing shipper fixture explicitly exercises the S3 configuration. For native Secrets Manager coverage, the relevant assertions are that the Lambda receives the secret ARN in `CORALOGIX_API_KEY` and its role can read the secret. An S3 invocation that delivers a log using those credentials demonstrates end-to-end behavior. Adding a layer to that invocation would leave the native path sufficient to explain success. [S3 notification](../../modules/coralogix-aws-shipper/S3.tf) · [Shipper configuration and IAM](../../modules/coralogix-aws-shipper/main.tf) · [Existing S3 fixture](../../tests/coralogix-aws-shipper/coralogix-aws-shipper.tf)

## What the old layer did

Immediately before #181, the S3 wrapper selected between two Lambda configurations. Both used `nodejs16.x` and `index.handler`. The ordinary function received `private_key` directly. With `secret_manager_enabled = true`, the wrapper selected `lambdaSM`, attached `[var.layer_arn]`, and set `AWS_LAMBDA_EXEC_WRAPPER=/opt/wrapper.sh`. Terraform either wrote the key to a secret named for the region and function or passed the existing secret name in `SECRET_NAME`. The function role could call `secretsmanager:GetSecretValue`, and the S3 notification targeted that function. This was a Node.js startup dependency. Reproduce with `git show 791dc94^:modules/s3/main.tf`. [Pre-removal S3 implementation](https://github.com/coralogix/terraform-coralogix-aws/blob/659821dc19c3966d1ffbee21b857933ccc092f15/modules/s3/main.tf)

PR #111 introduced the Rust module in December 2023. Its original Terraform already set the bootstrap handler, passed a Secrets Manager ARN in `CORALOGIX_API_KEY`, and granted secret-read access. The old S3 README directed users there before #181 removed the S3, CloudWatch and Kinesis wrappers on October 8, 2024. [Original Rust implementation](https://github.com/coralogix/terraform-coralogix-aws/blob/cb97623/modules/coralogix-aws-shipper/main.tf) · [Historical S3 deprecation notice](https://github.com/coralogix/terraform-coralogix-aws/blob/659821dc19c3966d1ffbee21b857933ccc092f15/modules/s3/README.md) · [Removal PR](https://github.com/coralogix/terraform-coralogix-aws/pull/181)

## If the owner requests attachment

1. A generic attachment feature would be an additive minor release. Expose optional `layers` on `modules/coralogix-aws-shipper` as `list(string)` with default `null`. Pass `layers = var.layers` to its existing `module "lambda"`. This would apply the supplied version ARNs to each Lambda created by that call. The pinned child already accepts that type and default, with up to five version ARNs. [Upstream v8.1.2 input](https://github.com/terraform-aws-modules/terraform-aws-lambda/blob/v8.1.2/variables.tf#L99-L103)
2. The attachment-only fixture would keep the local layer module, copy the S3 call from the existing shipper fixture (local source, EU1, test key, bucket, application and subsystem), and add `layers = [module.lambda-secretLayer.lambda_layer_version_arn]`. The output reference supplies the dependency. A plan could assert the version ARN on the Lambda. This tests the passthrough alone.
3. A functional restore is infeasible with the published contract. Terraform points to `lambda-secretLayer.zip` in a regional Coralogix bucket and advertises Node.js 14, 16 and 18. The repository establishes the expected shell entry point and Node.js contract. The archive contents and any JS filenames are unverified. AWS provides no managed wrapper startup on OS-only runtimes. Adding `provided.al2023` to the manifest cannot make the Rust bootstrap invoke the shim. A functional replacement would require an explicit bootstrap integration or a redesigned payload with a supported startup mechanism, runtime and architecture testing, and only then updated compatibility metadata. Acceptance would need a cold-start invocation proving that the replacement supplied the key with native secret resolution bypassed. There is no S3 requirement here that justifies implementing a second secret reader. [Layer publisher](../../modules/lambda-secretLayer/main.tf) · [AWS wrapper runtime support](https://docs.aws.amazon.com/lambda/latest/dg/runtimes-modify.html#wrapper-scripts)

## Example users and remaining consumers

The executable example calls the registry layer publisher and exports its version ARN. It attaches the layer to **nothing**. Its companion output also refers directly to an undeclared root resource, so the example directory as written has a validation error. Both S3 snippets in the README use the removed registry submodule, including the existing-secret example. [Example configuration](../../examples/lambda-secretLayer/lambda-secretLayer.tf) · [Companion output](../../examples/lambda-secretLayer/outputs.tf) · [Example README](../../examples/lambda-secretLayer/README.md)

For users following either S3 snippet, replace the old S3 module with the following call. Retain the source bucket, application, subsystem and any notification filters. Set the matching current Coralogix region code. Supply the existing secret's **full ARN** if the old example used a secret name. For a literal Send Your Data key, the shipper can create and populate the secret itself. Both paths run without the layer. [Shipper inputs](../../modules/coralogix-aws-shipper/variables.tf) · [Secret creation and ARN selection](../../modules/coralogix-aws-shipper/main.tf)

```hcl
module "s3" {
  source = "coralogix/aws/coralogix//modules/coralogix-aws-shipper"

  coralogix_region                 = "EU1"
  integration_type                 = "S3"
  s3_bucket_name                   = var.bucket_name
  application_name                 = "s3"
  subsystem_name                   = "logs"
  api_key                          = var.api_key_or_secret_arn
  store_api_key_in_secrets_manager = true
}
```

Review the Terraform plan for ownership of the bucket notification and any existing secret before cutover. Preserve a reused secret across removal of its old Terraform owner. Switch the notification once, send a test object and confirm delivery before retiring the old function. For users who deployed the publisher alone, inventory consumers of the regional version ARN before removing the module call or its outputs.

**Removal has a live dependency.** Both resource-metadata modules configure `layer_arn` and `/opt/wrapper.sh` for their Secrets Manager paths. The resource-metadata example explicitly passes this publisher's ARN. Both functions specify Node.js 22, outside the layer's advertised runtimes. These are current configuration references. Successful execution on Node.js 22 remains unverified. The Rust log shipper is a migration target for S3 logs only. [Metadata function](../../modules/resource-metadata/main.tf) · [Metadata SQS function](../../modules/resource-metadata-sqs/main.tf) · [Documented publisher consumer](../../examples/resource-metadata/README.md)

## Release scope

Keep #361 limited to removing the invalid fixture reference alongside its existing work. In a follow-up PR, retire the stale S3 examples, fix the standalone output if the example stays, and document that S3 users should use native secret handling. Retain the publisher and publication fixture while metadata consumers depend on them. Establish a supported secret path for both metadata functions and verify it at invocation before announcing a removal release. If the Node.js layer remains supported for metadata, its functional fixture belongs with a metadata consumer. Once those users have a tested migration and deprecation notice, remove the public layer module, example and fixture together in a major release.
