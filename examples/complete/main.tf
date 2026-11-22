terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.60"
    }
  }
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

  assume_role {
    role_arn = "arn:aws:iam::${var.log_archive_account_id}:role/OrganizationAccountAccessRole"
  }
}

provider "aws" {
  alias  = "security"
  region = var.region

  assume_role {
    role_arn = "arn:aws:iam::${var.security_account_id}:role/OrganizationAccountAccessRole"
  }
}

# 1. Organization, OUs and SCP guardrails (management account).
module "dojo" {
  source    = "../../"
  providers = { aws = aws.management }

  create_organization = false

  organizational_units = {
    security  = {}
    workloads = {}
    sandbox   = { parent = "workloads" }
  }

  guardrails = {
    allowed_regions       = var.allowed_regions
    exempt_principal_arns = var.exempt_principal_arns
  }

  guardrail_targets = ["sandbox"]
  tags              = var.tags
}

# 2. Immutable log archive (log archive account) and organization trail
#    (management account).
module "logging" {
  source = "../../modules/logging"
  providers = {
    aws            = aws.log_archive
    aws.management = aws.management
  }

  object_lock_mode           = "GOVERNANCE"
  object_lock_retention_days = 365
  tags                       = var.tags
}

# 3. GuardDuty, Security Hub, Inspector and Access Analyzer delegated to the
#    security account. Repeat per region.
module "security" {
  source = "../../modules/security"
  providers = {
    aws            = aws.security
    aws.management = aws.management
  }

  tags = var.tags
}

# 4. IAM Identity Center permission sets and assignments (management account).
module "identity" {
  source    = "../../modules/identity"
  providers = { aws = aws.management }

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

  account_assignments = [
    { permission_set = "Admin", group = "platform-admins", account_id = var.security_account_id },
    { permission_set = "ReadOnly", group = "auditors", account_id = var.log_archive_account_id },
  ]

  tags = var.tags
}

# 5. Secure defaults in a member account. Repeat per account (and region).
module "baseline_security" {
  source    = "../../modules/account-baseline"
  providers = { aws = aws.security }
}
