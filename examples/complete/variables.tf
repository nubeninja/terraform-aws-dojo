variable "region" {
  description = "Home region."
  type        = string
  default     = "eu-west-1"
}

variable "accounts" {
  description = "Member accounts to create in stage 1, passed to the root module (for example log_archive and security). Leave empty when they already exist."
  type = map(object({
    name  = string
    email = string
    ou    = optional(string)
  }))
  default = {}
}

variable "log_archive_account_id" {
  description = "ID of the log archive account. null in stage 1; set it for stage 2."
  type        = string
  default     = null
}

variable "security_account_id" {
  description = "ID of the security (audit) account. null in stage 1; set it for stage 2."
  type        = string
  default     = null
}

variable "allowed_regions" {
  description = "Regions in which actions stay allowed inside the guarded OU."
  type        = list(string)
  default     = ["eu-west-1", "eu-central-1", "us-east-1"]
}

variable "security_regions" {
  description = "Regions for GuardDuty, Security Hub and AWS Config. Must include var.region. [] means var.region only."
  type        = list(string)
  default     = ["eu-west-1", "eu-central-1", "us-east-1"]
}

variable "enable_central_enrollment" {
  description = "Enrol every existing account in GuardDuty, Security Hub (central configuration) and Inspector, not only accounts that join later."
  type        = bool
  default     = false
}

variable "enable_config" {
  description = "Turn on AWS Config in every account and region in security_regions, delivering to the log archive."
  type        = bool
  default     = true
}

variable "create_trail" {
  description = "Create the organization trail. Set false when the organization already has one you keep."
  type        = bool
  default     = true
}

variable "identity_center_region" {
  description = "Region where IAM Identity Center is enabled. null means var.region."
  type        = string
  default     = null
}

variable "exempt_principal_arns" {
  description = "Break-glass principals exempt from the guardrails."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Tags applied to every taggable resource."
  type        = map(string)
  default     = { ManagedBy = "terraform-aws-dojo" }
}
