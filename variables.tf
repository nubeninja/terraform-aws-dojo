variable "create_organization" {
  description = "Create the AWS Organization. Leave false to adopt an existing organization (the default). When false, the SCP policy type must already be enabled on the organization root."
  type        = bool
  default     = false
}

variable "feature_set" {
  description = "Organization feature set. Only used when create_organization is true. SCPs require ALL."
  type        = string
  default     = "ALL"
}

variable "aws_service_access_principals" {
  description = "AWS service principals to enable trusted access for. Applied both when the module creates the organization and when it adopts an existing one. The default covers every service the landing zone submodules use (CloudTrail, Config, CloudFormation StackSets, GuardDuty, Security Hub, Inspector, Access Analyzer, IAM Identity Center). Set [] to manage trusted access outside this module."
  type        = list(string)
  default = [
    "access-analyzer.amazonaws.com",
    "cloudtrail.amazonaws.com",
    "config.amazonaws.com",
    "guardduty.amazonaws.com",
    "inspector2.amazonaws.com",
    "member.org.stacksets.cloudformation.amazonaws.com",
    "securityhub.amazonaws.com",
    "sso.amazonaws.com",
  ]
  nullable = false
}

variable "enabled_policy_types" {
  description = "Organization policy types to enable on the root. Only used when create_organization is true."
  type        = list(string)
  default     = ["SERVICE_CONTROL_POLICY"]
}

variable "organizational_units" {
  description = "Organizational units keyed by name. Set parent to the key of a top-level OU for a child OU (two levels supported). The key \"root\" is reserved."
  type = map(object({
    parent = optional(string)
    tags   = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = !contains(keys(var.organizational_units), "root")
    error_message = "\"root\" is reserved for the organization root. Choose another OU name."
  }
}

variable "accounts" {
  description = "Member accounts to create, keyed by a stable identifier. ou is the key of an entry in organizational_units; null places the account under the root."
  type = map(object({
    name                       = string
    email                      = string
    ou                         = optional(string)
    role_name                  = optional(string, "OrganizationAccountAccessRole")
    iam_user_access_to_billing = optional(string, "DENY")
    close_on_deletion          = optional(bool, false)
    tags                       = optional(map(string), {})
  }))
  default = {}
}

variable "guardrails" {
  description = "SCP guardrail settings. Every guardrail is on by default; set a flag to false to opt out. allowed_regions = [] disables the region restriction."
  type = object({
    enabled                             = optional(bool, true)
    name_prefix                         = optional(string, "dojo")
    deny_leave_organization             = optional(bool, true)
    deny_root_user                      = optional(bool, true)
    deny_disable_security_services      = optional(bool, true)
    deny_disable_s3_public_access_block = optional(bool, true)
    require_imdsv2                      = optional(bool, true)
    deny_iam_users                      = optional(bool, true)
    allowed_regions                     = optional(list(string), [])
    region_restriction_exempt_actions   = optional(list(string))
    exempt_principal_arns               = optional(list(string), [])
  })
  default = {}
}

variable "guardrail_targets" {
  description = "Where to attach the guardrails: keys of organizational_units, and/or \"root\" for the organization root. Empty by default, so nothing is attached until you choose a target. Start with a sandbox OU, not the root. With guardrails enabled and no target, no SCPs are created and the plan shows a warning."
  type        = list(string)
  default     = []
  nullable    = false
}

variable "tags" {
  description = "Tags applied to every taggable resource."
  type        = map(string)
  default     = {}
}
