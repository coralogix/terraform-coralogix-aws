# cloudwatch-metrics-iam-role

- **Purpose:**
  - Provision an IAM role (with inline policy) to allow Coralogix to collect AWS metrics exposed via CloudWatch.

- **Required Variables:**
  - `coralogix_company_id` – Your Coralogix company ID.
  - `coralogix_region` – AWS region for deployment.
  - `role_name` – Name of the IAM role to create.
  - `external_id_secret` – Random prefix of at least 16 characters for the external ID used for `sts:AssumeRole` (formatted as `<external_id_secret>@<coralogix_company_id>`).

- **Module Usage Example:**

  ```hcl
  module "coralogix_role" {
    source = ""coralogix/aws/coralogix//modules/cloudwatch-metrics-iam-role""

    coralogix_company_id = "1234567"
    coralogix_region     = "US2"
    role_name            = "coralogix-aws-metrics-integration-role"
    external_id_secret   = "example_93a7bc12"
  }
