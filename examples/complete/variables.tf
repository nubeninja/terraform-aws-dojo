variable "region" {
  description = "Home region."
  type        = string
  default     = "eu-west-1"
}

variable "log_archive_account_id" {
  description = "ID of the existing log archive account."
  type        = string
}

variable "security_account_id" {
  description = "ID of the existing security (audit) account."
  type        = string
}

variable "allowed_regions" {
  description = "Regions in which actions stay allowed inside the guarded OU."
  type        = list(string)
  default     = ["eu-west-1", "eu-central-1", "us-east-1"]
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
