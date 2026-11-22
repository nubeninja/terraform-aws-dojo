variable "enable_guardduty" {
  description = "Delegate GuardDuty to the security account and auto-enable it for every account in the organization."
  type        = bool
  default     = true
}

variable "guardduty_finding_publishing_frequency" {
  description = "How often GuardDuty publishes updated findings."
  type        = string
  default     = "FIFTEEN_MINUTES"

  validation {
    condition     = contains(["FIFTEEN_MINUTES", "ONE_HOUR", "SIX_HOURS"], var.guardduty_finding_publishing_frequency)
    error_message = "guardduty_finding_publishing_frequency must be FIFTEEN_MINUTES, ONE_HOUR or SIX_HOURS."
  }
}

variable "enable_securityhub" {
  description = "Delegate Security Hub to the security account and auto-enable it for every account in the organization."
  type        = bool
  default     = true
}

variable "securityhub_standards" {
  description = "Security Hub standards to subscribe the security account to, as the part of the standards ARN after \"standards/\"."
  type        = list(string)
  default = [
    "aws-foundational-security-best-practices/v/1.0.0",
    "cis-aws-foundations-benchmark/v/3.0.0",
  ]
}

variable "enable_securityhub_in_management" {
  description = "Enable Security Hub in the management account as well, so findings about it reach the security account."
  type        = bool
  default     = true
}

variable "enable_inspector" {
  description = "Delegate Amazon Inspector to the security account and auto-enable it for every account in the organization."
  type        = bool
  default     = true
}

variable "inspector_resource_types" {
  description = "Resource types Amazon Inspector scans. Valid values: EC2, ECR, LAMBDA, LAMBDA_CODE."
  type        = list(string)
  default     = ["EC2", "ECR", "LAMBDA"]

  validation {
    condition     = alltrue([for t in var.inspector_resource_types : contains(["EC2", "ECR", "LAMBDA", "LAMBDA_CODE"], t)])
    error_message = "inspector_resource_types may only contain EC2, ECR, LAMBDA and LAMBDA_CODE."
  }
}

variable "enable_access_analyzer" {
  description = "Delegate IAM Access Analyzer to the security account and create an organization analyzer."
  type        = bool
  default     = true
}

variable "access_analyzer_name" {
  description = "Name of the organization analyzer."
  type        = string
  default     = "dojo-organization"
}

variable "tags" {
  description = "Tags applied to every taggable resource."
  type        = map(string)
  default     = {}
}
