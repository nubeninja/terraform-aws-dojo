module "organization" {
  source = "./modules/organization"

  create_organization           = var.create_organization
  feature_set                   = var.feature_set
  aws_service_access_principals = var.aws_service_access_principals
  enabled_policy_types          = var.enabled_policy_types
  organizational_units          = var.organizational_units
  accounts                      = var.accounts
  tags                          = var.tags
}

locals {
  guardrail_targets = {
    for t in toset(var.guardrail_targets) :
    t => t == "root" ? module.organization.root_id : module.organization.organizational_unit_ids[t]
  }
}

# Guardrails attach only where guardrail_targets says. The default is empty,
# so a plan with no target creates no SCPs instead of attaching them to the
# organization root.
check "guardrail_targets" {
  assert {
    condition     = !var.guardrails.enabled || length(var.guardrail_targets) > 0
    error_message = "guardrails.enabled is true but guardrail_targets is empty, so no SCPs are created. Set guardrail_targets to a sandbox OU key first, for example [\"sandbox\"]."
  }
}

module "guardrails" {
  source = "./modules/guardrails"
  count  = var.guardrails.enabled && length(var.guardrail_targets) > 0 ? 1 : 0

  targets                             = local.guardrail_targets
  name_prefix                         = var.guardrails.name_prefix
  exempt_principal_arns               = var.guardrails.exempt_principal_arns
  deny_leave_organization             = var.guardrails.deny_leave_organization
  deny_root_user                      = var.guardrails.deny_root_user
  deny_disable_security_services      = var.guardrails.deny_disable_security_services
  deny_disable_s3_public_access_block = var.guardrails.deny_disable_s3_public_access_block
  require_imdsv2                      = var.guardrails.require_imdsv2
  deny_iam_users                      = var.guardrails.deny_iam_users
  allowed_regions                     = var.guardrails.allowed_regions
  region_restriction_exempt_actions   = var.guardrails.region_restriction_exempt_actions
  tags                                = var.tags
}
