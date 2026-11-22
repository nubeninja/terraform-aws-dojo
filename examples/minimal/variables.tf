variable "region" {
  description = "Region for the AWS provider."
  type        = string
  default     = "eu-west-1"
}

variable "allowed_regions" {
  description = "Regions in which actions stay allowed inside the guarded OU."
  type        = list(string)
  default     = ["eu-west-1", "eu-central-1", "us-east-1"]
}

variable "exempt_principal_arns" {
  description = "Break-glass principals exempt from the guardrails, for example arn:aws:iam::*:role/aws-reserved/sso.amazonaws.com/*/AWSReservedSSO_Admin_*."
  type        = list(string)
  default     = []
}
