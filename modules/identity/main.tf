# IAM Identity Center permission sets, groups and account assignments.
#
# Run with credentials for the management account, or for the account that
# is the delegated administrator for IAM Identity Center.
#
# Prerequisite: IAM Identity Center is enabled for the organization (a
# one-time step in the console; there is no API to enable the organization
# instance).
#
# Identity Center lives in one region. Set identity_center_region when the
# provider's region is not that region.

data "aws_ssoadmin_instances" "this" {
  region = var.identity_center_region

  lifecycle {
    postcondition {
      condition     = length(self.arns) > 0
      error_message = "No IAM Identity Center instance found in this region. Enable Identity Center for the organization, and set identity_center_region (or the provider region) to the region where it is enabled."
    }
  }
}

locals {
  instance_arn      = tolist(data.aws_ssoadmin_instances.this.arns)[0]
  identity_store_id = tolist(data.aws_ssoadmin_instances.this.identity_store_ids)[0]

  managed_policy_attachments = merge([
    for ps, cfg in var.permission_sets : {
      for arn in cfg.managed_policy_arns : "${ps}/${arn}" => { permission_set = ps, arn = arn }
    }
  ]...)

  existing_group_names = toset([
    for a in values(var.account_assignments) : a.group if !contains(keys(var.groups), a.group)
  ])

  group_ids = merge(
    { for name, g in data.aws_identitystore_group.existing : name => g.group_id },
    { for name, g in aws_identitystore_group.this : name => g.group_id },
  )
}

resource "aws_ssoadmin_permission_set" "this" {
  for_each = var.permission_sets

  region           = var.identity_center_region
  instance_arn     = local.instance_arn
  name             = each.key
  description      = each.value.description
  session_duration = each.value.session_duration
  relay_state      = each.value.relay_state
  tags             = merge(var.tags, each.value.tags)
}

resource "aws_ssoadmin_managed_policy_attachment" "this" {
  for_each = local.managed_policy_attachments

  region             = var.identity_center_region
  instance_arn       = local.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this[each.value.permission_set].arn
  managed_policy_arn = each.value.arn
}

resource "aws_ssoadmin_permission_set_inline_policy" "this" {
  for_each = { for k, v in var.permission_sets : k => v if v.inline_policy != null }

  region             = var.identity_center_region
  instance_arn       = local.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this[each.key].arn
  inline_policy      = each.value.inline_policy
}

resource "aws_identitystore_group" "this" {
  for_each = var.groups

  region            = var.identity_center_region
  identity_store_id = local.identity_store_id
  display_name      = each.key
  description       = each.value.description
}

data "aws_identitystore_group" "existing" {
  for_each = local.existing_group_names

  region            = var.identity_center_region
  identity_store_id = local.identity_store_id

  alternate_identifier {
    unique_attribute {
      attribute_path  = "DisplayName"
      attribute_value = each.value
    }
  }
}

resource "aws_ssoadmin_account_assignment" "this" {
  for_each = var.account_assignments

  region             = var.identity_center_region
  instance_arn       = local.instance_arn
  permission_set_arn = try(aws_ssoadmin_permission_set.this[each.value.permission_set].arn, null)
  principal_type     = "GROUP"
  principal_id       = local.group_ids[each.value.group]
  target_type        = "AWS_ACCOUNT"
  target_id          = each.value.account_id

  lifecycle {
    precondition {
      condition     = contains(keys(var.permission_sets), each.value.permission_set)
      error_message = "Assignment ${each.key} references permission set \"${each.value.permission_set}\" which is not defined in permission_sets."
    }
  }

  depends_on = [
    aws_ssoadmin_managed_policy_attachment.this,
    aws_ssoadmin_permission_set_inline_policy.this,
  ]
}
