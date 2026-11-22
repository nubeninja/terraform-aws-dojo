# Organization-wide security services, administered from a delegated
# security (audit) account.
#
# Providers:
#   aws            - the security account that becomes delegated administrator
#   aws.management - the organization management account
#
# These services are regional. Call this module once per region you use.
#
# Prerequisite: trusted access is enabled in the organization for
# guardduty.amazonaws.com, securityhub.amazonaws.com, inspector2.amazonaws.com
# and access-analyzer.amazonaws.com.

data "aws_caller_identity" "security" {}
data "aws_partition" "current" {}
data "aws_region" "current" {}

locals {
  security_account_id = data.aws_caller_identity.security.account_id
  partition           = data.aws_partition.current.partition
  region              = data.aws_region.current.region
}

# ---------------------------------------------------------------------------
# GuardDuty
# ---------------------------------------------------------------------------

resource "aws_guardduty_detector" "security" {
  count = var.enable_guardduty ? 1 : 0

  enable                       = true
  finding_publishing_frequency = var.guardduty_finding_publishing_frequency
  tags                         = var.tags
}

resource "aws_guardduty_organization_admin_account" "this" {
  count    = var.enable_guardduty ? 1 : 0
  provider = aws.management

  admin_account_id = local.security_account_id

  depends_on = [aws_guardduty_detector.security]
}

resource "aws_guardduty_organization_configuration" "this" {
  count = var.enable_guardduty ? 1 : 0

  detector_id                      = aws_guardduty_detector.security[0].id
  auto_enable_organization_members = "ALL"

  depends_on = [aws_guardduty_organization_admin_account.this]
}

# ---------------------------------------------------------------------------
# Security Hub
# ---------------------------------------------------------------------------

resource "aws_securityhub_account" "management" {
  count    = var.enable_securityhub && var.enable_securityhub_in_management ? 1 : 0
  provider = aws.management

  enable_default_standards = false
}

resource "aws_securityhub_account" "security" {
  count = var.enable_securityhub ? 1 : 0

  enable_default_standards = false
}

resource "aws_securityhub_organization_admin_account" "this" {
  count    = var.enable_securityhub ? 1 : 0
  provider = aws.management

  admin_account_id = local.security_account_id

  depends_on = [aws_securityhub_account.security, aws_securityhub_account.management]
}

resource "aws_securityhub_organization_configuration" "this" {
  count = var.enable_securityhub ? 1 : 0

  auto_enable           = true
  auto_enable_standards = "DEFAULT"

  depends_on = [aws_securityhub_organization_admin_account.this]
}

resource "aws_securityhub_standards_subscription" "this" {
  for_each = var.enable_securityhub ? toset(var.securityhub_standards) : toset([])

  standards_arn = "arn:${local.partition}:securityhub:${local.region}::standards/${each.value}"

  depends_on = [aws_securityhub_account.security]
}

# ---------------------------------------------------------------------------
# Amazon Inspector
# ---------------------------------------------------------------------------

resource "aws_inspector2_delegated_admin_account" "this" {
  count    = var.enable_inspector ? 1 : 0
  provider = aws.management

  account_id = local.security_account_id
}

resource "aws_inspector2_enabler" "security" {
  count = var.enable_inspector ? 1 : 0

  account_ids    = [local.security_account_id]
  resource_types = var.inspector_resource_types

  depends_on = [aws_inspector2_delegated_admin_account.this]
}

resource "aws_inspector2_organization_configuration" "this" {
  count = var.enable_inspector ? 1 : 0

  auto_enable {
    ec2         = contains(var.inspector_resource_types, "EC2")
    ecr         = contains(var.inspector_resource_types, "ECR")
    lambda      = contains(var.inspector_resource_types, "LAMBDA")
    lambda_code = contains(var.inspector_resource_types, "LAMBDA_CODE")
  }

  depends_on = [aws_inspector2_enabler.security]
}

# ---------------------------------------------------------------------------
# IAM Access Analyzer
# ---------------------------------------------------------------------------

resource "aws_organizations_delegated_administrator" "access_analyzer" {
  count    = var.enable_access_analyzer ? 1 : 0
  provider = aws.management

  account_id        = local.security_account_id
  service_principal = "access-analyzer.amazonaws.com"
}

resource "aws_accessanalyzer_analyzer" "organization" {
  count = var.enable_access_analyzer ? 1 : 0

  analyzer_name = var.access_analyzer_name
  type          = "ORGANIZATION"
  tags          = var.tags

  depends_on = [aws_organizations_delegated_administrator.access_analyzer]
}
