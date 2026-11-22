variable "permission_sets" {
  description = "IAM Identity Center permission sets keyed by name. managed_policy_arns are AWS or customer managed policy ARNs; inline_policy is a JSON policy document."
  type = map(object({
    description         = optional(string)
    session_duration    = optional(string, "PT4H")
    relay_state         = optional(string)
    managed_policy_arns = optional(list(string), [])
    inline_policy       = optional(string)
    tags                = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for k, v in var.permission_sets : can(regex("^PT([1-9]|1[0-2])H$", v.session_duration))])
    error_message = "session_duration must be between PT1H and PT12H."
  }
}

variable "groups" {
  description = "Identity Store groups to create, keyed by display name. Leave empty when groups come from an external identity provider through SCIM."
  type = map(object({
    description = optional(string)
  }))
  default = {}
}

variable "account_assignments" {
  description = "Grants of a permission set to a group in an account, keyed by a static label you choose (for example \"security-admins\"). The key must be known at plan time; account_id may be computed, for example module.dojo.account_ids[\"security\"] in the same run. group is a key of groups or the display name of an existing group (for example one synced by SCIM)."
  type = map(object({
    permission_set = string
    group          = string
    account_id     = string
  }))
  default = {}

  validation {
    condition     = alltrue([for a in values(var.account_assignments) : can(regex("^[0-9]{12}$", a.account_id))])
    error_message = "Every account_id must be a 12-digit AWS account ID."
  }
}

variable "identity_center_region" {
  description = "Region where IAM Identity Center is enabled. null uses the provider's region. Identity Center has a single home region per organization; resources looked up or created in any other region fail."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags applied to every taggable resource."
  type        = map(string)
  default     = {}
}
