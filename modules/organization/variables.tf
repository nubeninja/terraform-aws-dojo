variable "create_organization" {
  description = "Create the AWS Organization. Leave false to adopt an existing organization (the default). When false, the SCP policy type must already be enabled on the organization root."
  type        = bool
  default     = false
}

variable "feature_set" {
  description = "Organization feature set. Only used when create_organization is true. SCPs require ALL."
  type        = string
  default     = "ALL"

  validation {
    condition     = contains(["ALL", "CONSOLIDATED_BILLING"], var.feature_set)
    error_message = "feature_set must be ALL or CONSOLIDATED_BILLING."
  }
}

variable "aws_service_access_principals" {
  description = "AWS service principals to enable trusted access for (for example cloudtrail.amazonaws.com). Set on the organization resource when create_organization is true, and enabled one by one on the existing organization when it is false. Principals enabled outside this list are left alone."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for p in var.aws_service_access_principals : can(regex("^[a-z0-9.-]+\\.amazonaws\\.com$", p))])
    error_message = "Each service principal must look like <service>.amazonaws.com."
  }
}

variable "enabled_policy_types" {
  description = "Organization policy types to enable on the root. Only used when create_organization is true."
  type        = list(string)
  default     = ["SERVICE_CONTROL_POLICY"]
}

variable "organizational_units" {
  description = "Organizational units keyed by name. Set parent to the key of a top-level OU to create a child OU (two levels supported). Leave parent null for a top-level OU."
  type = map(object({
    parent = optional(string)
    tags   = optional(map(string), {})
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, v in var.organizational_units :
      v.parent == null ? true : (
        # HCL does not short-circuit &&, so look the parent up with try().
        try(var.organizational_units[v.parent].parent == null, false)
      )
    ])
    error_message = "Each OU parent must be the key of an existing top-level OU (an OU whose own parent is null). Only two levels are supported."
  }
}

variable "accounts" {
  description = "Member accounts to create, keyed by a stable identifier. ou is the key of an entry in organizational_units; leave null to place the account directly under the root."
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

  validation {
    condition     = alltrue([for k, v in var.accounts : can(regex("^[^@[:space:]]+@[^@[:space:]]+\\.[^@[:space:]]+$", v.email))])
    error_message = "Every account email must be a valid email address."
  }

  validation {
    condition     = alltrue([for k, v in var.accounts : contains(["ALLOW", "DENY"], v.iam_user_access_to_billing)])
    error_message = "iam_user_access_to_billing must be ALLOW or DENY."
  }
}

variable "tags" {
  description = "Tags applied to every taggable resource. Per-resource tags are merged on top."
  type        = map(string)
  default     = {}
}
