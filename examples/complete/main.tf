terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.39"
    }
  }
}

# Two stages, one configuration:
#
#   Stage 1: leave log_archive_account_id and security_account_id null. Only
#            the organization, OUs, accounts, trusted access and guardrails
#            are planned. Create the log archive and security accounts here
#            (var.accounts) or use existing ones.
#   Stage 2: set log_archive_account_id and security_account_id (for example
#            from `terraform output account_ids`) and apply again. The
#            providers below can then assume a role in those accounts, and the
#            logging, security, identity and baseline modules are planned.
#
# Provider configurations cannot depend on values that are only known after
# apply, which is why the account IDs come in as variables in stage 2.

locals {
  stage_two = var.log_archive_account_id != null && var.security_account_id != null
}

# Credentials for the MANAGEMENT account. The other accounts are reached by
# assuming the role the organization creates in every new account.
provider "aws" {
  alias  = "management"
  region = var.region
}

provider "aws" {
  alias  = "log_archive"
  region = var.region

  # No role to assume in stage 1; nothing uses this provider then.
  dynamic "assume_role" {
    for_each = var.log_archive_account_id == null ? [] : [var.log_archive_account_id]
    content {
      role_arn = "arn:aws:iam::${assume_role.value}:role/OrganizationAccountAccessRole"
    }
  }
}

provider "aws" {
  alias  = "security"
  region = var.region

  dynamic "assume_role" {
    for_each = var.security_account_id == null ? [] : [var.security_account_id]
    content {
      role_arn = "arn:aws:iam::${assume_role.value}:role/OrganizationAccountAccessRole"
    }
  }
}

# 1. Organization, OUs, accounts, trusted access and SCP guardrails
#    (management account). Stage 1 and 2.
module "dojo" {
  source    = "../../"
  providers = { aws = aws.management }

  # Adopt the existing organization. Trusted access for the landing zone
  # services is enabled on it (aws_service_access_principals default).
  create_organization = false

  organizational_units = {
    security  = {}
    workloads = {}
    sandbox   = { parent = "workloads" }
  }

  accounts = var.accounts

  guardrails = {
    allowed_regions       = var.allowed_regions
    exempt_principal_arns = var.exempt_principal_arns
  }

  guardrail_targets = ["sandbox"]
  tags              = var.tags
}

# 2. Immutable log archive (log archive account) and organization trail
#    (management account). Stage 2.
module "logging" {
  source = "../../modules/logging"
  count  = local.stage_two ? 1 : 0
  providers = {
    aws            = aws.log_archive
    aws.management = aws.management
  }

  object_lock_mode           = "GOVERNANCE"
  object_lock_retention_days = 365
  enable_config_delivery     = var.enable_config

  # If the organization already has an organization trail, a second one is
  # billed as an additional copy of management events. Set false to only
  # build the archive.
  create_trail = var.create_trail

  tags = var.tags
}

# 3. GuardDuty, Security Hub, Inspector, Access Analyzer and (optionally)
#    AWS Config, delegated to the security account. GuardDuty, Security Hub
#    and Config cover every region in security_regions. Stage 2.
module "security" {
  source = "../../modules/security"
  count  = local.stage_two ? 1 : 0
  providers = {
    aws            = aws.security
    aws.management = aws.management
  }

  regions = var.security_regions

  enable_central_enrollment = var.enable_central_enrollment

  enable_config               = var.enable_config
  config_delivery_bucket_name = try(module.logging[0].bucket_name, null)
  config_kms_key_arn          = try(module.logging[0].kms_key_arn, null)
  config_target_ids           = [module.dojo.root_id]

  tags = var.tags
}

# 4. IAM Identity Center permission sets and assignments (management account).
#    Assignment keys are static labels, so account IDs may come from
#    module.dojo.account_ids in the same run. Stage 2.
module "identity" {
  source    = "../../modules/identity"
  count     = local.stage_two ? 1 : 0
  providers = { aws = aws.management }

  # Identity Center has one home region. Set this when it is not var.region.
  identity_center_region = var.identity_center_region

  permission_sets = {
    Admin = {
      description         = "Full administrator access."
      session_duration    = "PT1H"
      managed_policy_arns = ["arn:aws:iam::aws:policy/AdministratorAccess"]
    }
    ReadOnly = {
      description         = "Read-only access."
      managed_policy_arns = ["arn:aws:iam::aws:policy/ReadOnlyAccess"]
    }
  }

  groups = {
    platform-admins = { description = "Platform team administrators." }
    auditors        = { description = "Read-only auditors." }
  }

  account_assignments = {
    security-admins = { permission_set = "Admin", group = "platform-admins", account_id = var.security_account_id }
    log-auditors    = { permission_set = "ReadOnly", group = "auditors", account_id = var.log_archive_account_id }
  }

  tags = var.tags
}

# 5. Secure defaults in a member account. Repeat per account (and region).
#    Stage 2.
module "baseline_security" {
  source    = "../../modules/account-baseline"
  count     = local.stage_two ? 1 : 0
  providers = { aws = aws.security }
}
