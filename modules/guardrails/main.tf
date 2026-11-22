# SCP library. Statements are grouped into at most three policies so that a
# target stays well under the AWS limit of five SCPs (FullAWSAccess counts).
#   core      - protects the organization and the security tooling
#   hardening - secure defaults for compute and identity
#   region    - region restriction (only when allowed_regions is set)
#
# Note: SCPs never apply to the management account.

locals {
  exempt_condition = length(var.exempt_principal_arns) > 0 ? [
    {
      test     = "ArnNotLike"
      variable = "aws:PrincipalArn"
      values   = var.exempt_principal_arns
    }
  ] : []

  statements = {
    deny_leave_organization = {
      enabled     = var.deny_leave_organization
      group       = "core"
      sid         = "DenyLeaveOrganization"
      actions     = ["organizations:LeaveOrganization"]
      not_actions = []
      resources   = ["*"]
      conditions  = []
    }

    deny_root_user = {
      enabled     = var.deny_root_user
      group       = "core"
      sid         = "DenyRootUser"
      actions     = ["*"]
      not_actions = []
      resources   = ["*"]
      conditions = [
        {
          test     = "StringLike"
          variable = "aws:PrincipalArn"
          values   = ["arn:*:iam::*:root"]
        }
      ]
    }

    deny_disable_security_services = {
      enabled = var.deny_disable_security_services
      group   = "core"
      sid     = "DenyDisableSecurityServices"
      actions = [
        "access-analyzer:DeleteAnalyzer",
        "cloudtrail:DeleteTrail",
        "cloudtrail:PutEventSelectors",
        "cloudtrail:StopLogging",
        "cloudtrail:UpdateTrail",
        "config:DeleteConfigurationRecorder",
        "config:DeleteDeliveryChannel",
        "config:StopConfigurationRecorder",
        "guardduty:DeleteDetector",
        "guardduty:DisassociateFromAdministratorAccount",
        "guardduty:DisassociateFromMasterAccount",
        "securityhub:DisableSecurityHub",
        "securityhub:DisassociateFromAdministratorAccount",
        "securityhub:DisassociateFromMasterAccount",
      ]
      not_actions = []
      resources   = ["*"]
      conditions  = []
    }

    deny_disable_s3_public_access_block = {
      enabled     = var.deny_disable_s3_public_access_block
      group       = "core"
      sid         = "DenyChangeS3AccountPublicAccessBlock"
      actions     = ["s3:PutAccountPublicAccessBlock"]
      not_actions = []
      resources   = ["*"]
      conditions  = []
    }

    require_imdsv2 = {
      enabled     = var.require_imdsv2
      group       = "hardening"
      sid         = "RequireImdsV2"
      actions     = ["ec2:RunInstances"]
      not_actions = []
      resources   = ["arn:aws:ec2:*:*:instance/*"]
      conditions = [
        {
          test     = "StringNotEquals"
          variable = "ec2:MetadataHttpTokens"
          values   = ["required"]
        }
      ]
    }

    deny_iam_users = {
      enabled = var.deny_iam_users
      group   = "hardening"
      sid     = "DenyIamUsersAndAccessKeys"
      actions = [
        "iam:CreateAccessKey",
        "iam:CreateLoginProfile",
        "iam:CreateUser",
      ]
      not_actions = []
      resources   = ["*"]
      conditions  = []
    }

    restrict_regions = {
      enabled     = length(var.allowed_regions) > 0
      group       = "region"
      sid         = "DenyOutsideAllowedRegions"
      actions     = []
      not_actions = var.region_restriction_exempt_actions
      resources   = ["*"]
      conditions = [
        {
          test     = "StringNotEquals"
          variable = "aws:RequestedRegion"
          values   = var.allowed_regions
        }
      ]
    }
  }

  enabled_statements = { for k, s in local.statements : k => s if s.enabled }
  groups             = toset([for s in local.enabled_statements : s.group])

  policy_names = {
    core      = "${var.name_prefix}-core-protection"
    hardening = "${var.name_prefix}-hardening"
    region    = "${var.name_prefix}-region-restriction"
  }

  policy_descriptions = {
    core      = "Protects the organization and the security tooling from being disabled."
    hardening = "Secure defaults for compute and identity."
    region    = "Denies actions outside the allowed regions."
  }

  attachments = {
    for pair in setproduct(sort(tolist(local.groups)), sort(keys(var.targets))) :
    "${pair[0]}/${pair[1]}" => { group = pair[0], target = pair[1] }
  }
}

data "aws_iam_policy_document" "scp" {
  for_each = local.groups

  dynamic "statement" {
    for_each = { for k, s in local.enabled_statements : k => s if s.group == each.key }

    content {
      sid         = statement.value.sid
      effect      = "Deny"
      actions     = length(statement.value.actions) > 0 ? statement.value.actions : null
      not_actions = length(statement.value.not_actions) > 0 ? statement.value.not_actions : null
      resources   = statement.value.resources

      dynamic "condition" {
        for_each = concat(statement.value.conditions, local.exempt_condition)

        content {
          test     = condition.value.test
          variable = condition.value.variable
          values   = condition.value.values
        }
      }
    }
  }
}

resource "aws_organizations_policy" "this" {
  for_each = local.groups

  name        = local.policy_names[each.key]
  description = local.policy_descriptions[each.key]
  type        = "SERVICE_CONTROL_POLICY"
  content     = data.aws_iam_policy_document.scp[each.key].json
  tags        = var.tags
}

resource "aws_organizations_policy_attachment" "this" {
  for_each = local.attachments

  policy_id = aws_organizations_policy.this[each.value.group].id
  target_id = var.targets[each.value.target]
}
