variable "name_prefix" {
  description = "Prefix for resource names."
  type        = string
  default     = "dojo"
}

variable "bucket_name" {
  description = "Name of the log archive bucket. Defaults to <name_prefix>-cloudtrail-<log archive account ID>-<region>."
  type        = string
  default     = null
}

variable "object_lock_mode" {
  description = "Default S3 Object Lock mode for log objects. GOVERNANCE lets principals with s3:BypassGovernanceRetention remove objects; COMPLIANCE cannot be shortened or removed by anyone, including the root user, until retention ends."
  type        = string
  default     = "GOVERNANCE"

  validation {
    condition     = contains(["GOVERNANCE", "COMPLIANCE"], var.object_lock_mode)
    error_message = "object_lock_mode must be GOVERNANCE or COMPLIANCE."
  }
}

variable "object_lock_retention_days" {
  description = "Default Object Lock retention for each log object, in days."
  type        = number
  default     = 365

  validation {
    condition     = var.object_lock_retention_days >= 1
    error_message = "object_lock_retention_days must be at least 1."
  }
}

variable "transition_to_glacier_days" {
  description = "Move log objects to S3 Glacier Flexible Retrieval after this many days. null keeps them in S3 Standard."
  type        = number
  default     = 90
}

variable "expiration_days" {
  description = "Expire log objects after this many days. null keeps them forever. Must be longer than object_lock_retention_days."
  type        = number
  default     = null
}

variable "kms_key_deletion_window_days" {
  description = "Waiting period before the CMK is deleted after it is scheduled for deletion."
  type        = number
  default     = 30

  validation {
    condition     = var.kms_key_deletion_window_days >= 7 && var.kms_key_deletion_window_days <= 30
    error_message = "kms_key_deletion_window_days must be between 7 and 30."
  }
}

variable "log_reader_principal_arns" {
  description = "IAM principal ARNs (for example a security tooling role in the audit account) allowed to read and decrypt the logs."
  type        = list(string)
  default     = []
}

variable "access_log_bucket" {
  description = "Name of an existing bucket that receives S3 server access logs for the log archive bucket. null disables access logging."
  type        = string
  default     = null
}

variable "enable_config_delivery" {
  description = "Let AWS Config in every account of the organization deliver to the log archive bucket (prefix AWSLogs/<account>/Config/) and use the CMK. Turn on together with enable_config in the security module."
  type        = bool
  default     = false
}

variable "create_trail" {
  description = "Create the organization CloudTrail in the management account. Set false to only build the log archive. If the organization already has an organization trail, a second one is billed as an additional copy of management events: set false, or remove the old trail after this one delivers."
  type        = bool
  default     = true
}

variable "trail_name" {
  description = "Name of the organization trail."
  type        = string
  default     = "dojo-org-trail"
}

variable "tags" {
  description = "Tags applied to every taggable resource."
  type        = map(string)
  default     = {}
}
