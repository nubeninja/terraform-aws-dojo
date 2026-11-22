variable "s3_block_public_access" {
  description = "Turn on all four account-level S3 Block Public Access settings."
  type        = bool
  default     = true
}

variable "ebs_encryption_by_default" {
  description = "Encrypt new EBS volumes and snapshot copies by default in this region."
  type        = bool
  default     = true
}

variable "ebs_default_kms_key_arn" {
  description = "Customer managed KMS key for default EBS encryption. null uses the AWS managed key aws/ebs."
  type        = string
  default     = null
}

variable "block_public_ebs_snapshots" {
  description = "Block public sharing of EBS snapshots in this region."
  type        = bool
  default     = true
}

variable "block_public_amis" {
  description = "Block new public sharing of AMIs in this region."
  type        = bool
  default     = true
}

variable "require_imdsv2_by_default" {
  description = "Set the account default for new EC2 instances to require IMDSv2 in this region."
  type        = bool
  default     = true
}

variable "password_policy" {
  description = "IAM password policy. Matters only where IAM users exist; set enabled = false to leave the account default. Upper, lower, number and symbol characters are always required."
  type = object({
    enabled                        = optional(bool, true)
    minimum_password_length        = optional(number, 14)
    allow_users_to_change_password = optional(bool, true)
    max_password_age               = optional(number, 90)
    password_reuse_prevention      = optional(number, 24)
  })
  default = {}

  validation {
    condition     = var.password_policy.minimum_password_length >= 14
    error_message = "minimum_password_length must be at least 14 (CIS recommendation)."
  }

  validation {
    condition     = var.password_policy.max_password_age >= 1 && var.password_policy.max_password_age <= 90
    error_message = "max_password_age must be between 1 and 90 days."
  }
}

variable "account_alias" {
  description = "IAM account alias. null leaves it unset."
  type        = string
  default     = null
}
