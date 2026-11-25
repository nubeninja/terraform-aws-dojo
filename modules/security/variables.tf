variable "regions" {
  description = "Regions for GuardDuty, Security Hub and AWS Config. [] means the provider's region only. When set, it must include the provider's region (the home region). Keep it inside the guardrails allowed_regions."
  type        = list(string)
  default     = []
  nullable    = false
}

variable "enable_central_enrollment" {
  description = "Enrol every existing account in the organization, not only accounts that join later. GuardDuty auto-enables ALL members, Security Hub switches to central configuration (a configuration policy associated with the organization root, managed from the security account in the home region), and Inspector associates and activates every active member account. Off by default because it turns on paid services in every account."
  type        = bool
  default     = false
  nullable    = false
}

variable "securityhub_configuration_policy_name" {
  description = "Name of the Security Hub central configuration policy. Only used when enable_central_enrollment is true."
  type        = string
  default     = "dojo"
}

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

variable "enable_securityhub_finding_aggregator" {
  description = "Aggregate Security Hub findings from the other regions in regions into the home region."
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

variable "create_access_analyzer_service_linked_role" {
  description = "Create the IAM Access Analyzer service-linked role in the management account, which the organization analyzer needs. Set false when the role already exists and you do not want to import it (module.<name>.aws_iam_service_linked_role.access_analyzer[0])."
  type        = bool
  default     = true
  nullable    = false
}

variable "access_analyzer_name" {
  description = "Name of the organization analyzer."
  type        = string
  default     = "dojo-organization"
}

variable "enable_config" {
  description = "Turn on AWS Config: recorders in member accounts (CloudFormation StackSet to config_target_ids) and in the management account, delivery to the log archive bucket, and an organization aggregator in the security account. Security Hub controls need Config to produce results. Costs money per recorded configuration item."
  type        = bool
  default     = false
}

variable "config_delivery_bucket_name" {
  description = "Bucket that receives AWS Config snapshots and history, normally the logging module's bucket_name (with enable_config_delivery = true). Required when enable_config is true."
  type        = string
  default     = null
}

variable "config_kms_key_arn" {
  description = "KMS key that encrypts AWS Config deliveries, normally the logging module's kms_key_arn. null uses the bucket's default encryption."
  type        = string
  default     = null
}

variable "config_target_ids" {
  description = "Organization root ID or OU IDs whose member accounts get an AWS Config recorder through the StackSet, including accounts that join later. [] skips member accounts."
  type        = list(string)
  default     = []
  nullable    = false
}

variable "config_include_management_account" {
  description = "Create AWS Config recorders in the management account too (StackSets never deploy there)."
  type        = bool
  default     = true
}

variable "config_name" {
  description = "Name of the AWS Config recorder, delivery channel and aggregator, and prefix of the IAM roles and StackSet."
  type        = string
  default     = "dojo"
}

variable "config_delivery_frequency" {
  description = "How often AWS Config delivers configuration snapshots."
  type        = string
  default     = "TwentyFour_Hours"

  validation {
    condition     = contains(["One_Hour", "Three_Hours", "Six_Hours", "Twelve_Hours", "TwentyFour_Hours"], var.config_delivery_frequency)
    error_message = "config_delivery_frequency must be One_Hour, Three_Hours, Six_Hours, Twelve_Hours or TwentyFour_Hours."
  }
}

variable "tags" {
  description = "Tags applied to every taggable resource."
  type        = map(string)
  default     = {}
}
