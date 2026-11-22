resource "aws_organizations_organization" "this" {
  count = var.create_organization ? 1 : 0

  feature_set                   = var.feature_set
  aws_service_access_principals = var.aws_service_access_principals
  enabled_policy_types          = var.enabled_policy_types
}

data "aws_organizations_organization" "this" {
  count = var.create_organization ? 0 : 1
}

# Trusted access for an adopted organization. When the module creates the
# organization, aws_service_access_principals is set on the organization
# resource instead, so the two never manage the same principal.
resource "aws_organizations_aws_service_access" "this" {
  for_each = var.create_organization ? toset([]) : toset(var.aws_service_access_principals)

  service_principal = each.value
}

locals {
  root_id               = var.create_organization ? aws_organizations_organization.this[0].roots[0].id : data.aws_organizations_organization.this[0].roots[0].id
  organization_id       = var.create_organization ? aws_organizations_organization.this[0].id : data.aws_organizations_organization.this[0].id
  organization_arn      = var.create_organization ? aws_organizations_organization.this[0].arn : data.aws_organizations_organization.this[0].arn
  management_account_id = var.create_organization ? aws_organizations_organization.this[0].master_account_id : data.aws_organizations_organization.this[0].master_account_id

  top_level_ous = { for k, v in var.organizational_units : k => v if v.parent == null }
  child_ous     = { for k, v in var.organizational_units : k => v if v.parent != null }
}

resource "aws_organizations_organizational_unit" "top" {
  for_each = local.top_level_ous

  name      = each.key
  parent_id = local.root_id
  tags      = merge(var.tags, each.value.tags)
}

resource "aws_organizations_organizational_unit" "child" {
  for_each = local.child_ous

  name      = each.key
  parent_id = aws_organizations_organizational_unit.top[each.value.parent].id
  tags      = merge(var.tags, each.value.tags)
}

locals {
  ou_ids = merge(
    { for k, o in aws_organizations_organizational_unit.top : k => o.id },
    { for k, o in aws_organizations_organizational_unit.child : k => o.id },
  )
}

resource "aws_organizations_account" "this" {
  for_each = var.accounts

  name                       = each.value.name
  email                      = each.value.email
  parent_id                  = each.value.ou == null ? local.root_id : local.ou_ids[each.value.ou]
  role_name                  = each.value.role_name
  iam_user_access_to_billing = each.value.iam_user_access_to_billing
  close_on_deletion          = each.value.close_on_deletion
  tags                       = merge(var.tags, each.value.tags)

  lifecycle {
    # role_name and iam_user_access_to_billing can only be set at creation.
    ignore_changes = [role_name, iam_user_access_to_billing]

    precondition {
      condition     = each.value.ou == null || contains(keys(var.organizational_units), each.value.ou)
      error_message = "Account ${each.key} references ou \"${coalesce(each.value.ou, "none")}\" which is not defined in organizational_units."
    }
  }
}
