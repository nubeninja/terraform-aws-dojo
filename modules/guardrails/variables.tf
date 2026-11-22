variable "targets" {
  description = "Where to attach the SCPs, as a map of a static label to a root or OU ID (for example { root = \"r-abcd\" }). Keys must be known at plan time; values may be computed."
  type        = map(string)

  validation {
    condition     = length(var.targets) > 0
    error_message = "targets must contain at least one root or OU."
  }
}

variable "name_prefix" {
  description = "Prefix for the SCP names."
  type        = string
  default     = "dojo"
}

variable "exempt_principal_arns" {
  description = "IAM principal ARN patterns exempted from every guardrail (for example a break-glass role). Supports wildcards."
  type        = list(string)
  default     = []
}

variable "deny_leave_organization" {
  description = "Deny organizations:LeaveOrganization."
  type        = bool
  default     = true
}

variable "deny_root_user" {
  description = "Deny all actions by the root user of member accounts."
  type        = bool
  default     = true
}

variable "deny_disable_security_services" {
  description = "Deny stopping or deleting CloudTrail, AWS Config, GuardDuty, Security Hub and IAM Access Analyzer."
  type        = bool
  default     = true
}

variable "deny_disable_s3_public_access_block" {
  description = "Deny changing the account-level S3 Block Public Access settings."
  type        = bool
  default     = true
}

variable "require_imdsv2" {
  description = "Deny launching EC2 instances that do not require IMDSv2."
  type        = bool
  default     = true
}

variable "deny_iam_users" {
  description = "Deny creating IAM users, access keys and console login profiles. Use SSO instead."
  type        = bool
  default     = true
}

variable "allowed_regions" {
  description = "Regions in which actions are allowed. An empty list disables the region restriction. Include us-east-1 if you use CloudFront or ACM for CloudFront."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for r in var.allowed_regions : can(regex("^[a-z]{2}(-[a-z]+)+-[0-9]+$", r))])
    error_message = "allowed_regions must contain valid AWS region names such as eu-west-1."
  }
}

variable "region_restriction_exempt_actions" {
  description = "Actions exempt from the region restriction (global services). Review this list for your environment."
  type        = list(string)
  nullable    = false
  default = [
    "aws-marketplace-management:*",
    "aws-marketplace:*",
    "aws-portal:*",
    "budgets:*",
    "ce:*",
    "cloudfront:*",
    "cur:*",
    "directconnect:*",
    "ec2:DescribeRegions",
    "ec2:DescribeTransitGateways",
    "ec2:DescribeVpnGateways",
    "fms:*",
    "globalaccelerator:*",
    "health:*",
    "iam:*",
    "networkmanager:*",
    "organizations:*",
    "pricing:*",
    "route53:*",
    "route53domains:*",
    "route53-recovery-cluster:*",
    "route53-recovery-control-config:*",
    "route53-recovery-readiness:*",
    "s3:GetAccountPublic*",
    "s3:ListAllMyBuckets",
    "s3:ListMultiRegionAccessPoints",
    "s3:PutAccountPublic*",
    "shield:*",
    "sts:*",
    "support:*",
    "trustedadvisor:*",
    "waf-regional:*",
    "waf:*",
    "wafv2:*",
    "wellarchitected:*",
  ]
}

variable "tags" {
  description = "Tags applied to the SCPs."
  type        = map(string)
  default     = {}
}
