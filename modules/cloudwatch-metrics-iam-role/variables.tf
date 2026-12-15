variable "coralogix_company_id" {
  description = "Coralogix company ID, used for security validation. Found in Settings > Send Your Data > Company ID"
  type        = string

  validation {
    condition     = can(regex("^[0-9]+$", var.coralogix_company_id))
    error_message = "Use the numeric company ID of the Coralogix team that will assume the role."
  }
}


variable "external_id_secret" {
  description = "Random prefix of the external ID, 16 to 1224 characters. The module appends @ and the company ID."
  type        = string

  validation {
    condition     = length(var.external_id_secret) >= 16 && length(var.external_id_secret) <= 1224 && can(regex("^[A-Za-z0-9_+=,.:/-]+$", var.external_id_secret))
    error_message = "The external_id_secret must be 16-1224 characters long and may only contain alphanumeric characters and the symbols +, =, ,, ., _, :, /, - (no whitespace allowed)."
  }
}

variable "coralogix_region" {
  description = "Location of Coralogix account."
  type        = string
  default     = "US2"
  validation {
    condition     = contains(["dev", "staging", "EU1", "EU2", "AP1", "AP2", "AP3", "US1", "US2", "US3"], var.coralogix_region)
    error_message = "The coralogix_region must be one of: dev, staging, EU1, EU2, AP1, AP2, AP3, US1, US2, US3."
  }
}

variable "custom_coralogix_region" {
  description = "location of coralogix account."
  type        = string
  default     = ""
}

variable "role_name" {
  description = "The name of the AWS IAM Role that will be created. Must be at most 64 characters and may only contain alphanumeric characters and the symbols +, =, ,, ., @, _, -."
  type        = string
  default     = "coralogix-aws-metrics-integration-role"

  validation {
    condition     = length(var.role_name) <= 64 && can(regex("^[A-Za-z0-9+=,\\.@_-]+$", var.role_name))
    error_message = "role_name must be at most 64 characters and may only contain alphanumeric characters and the symbols +, =, ,, ., @, _, -."
  }
}
