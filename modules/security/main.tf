# Organization-wide security services, administered from a delegated
# security (audit) account.
#
# Providers:
#   aws            - the security account that becomes delegated administrator
#                    (its region is the home region)
#   aws.management - the organization management account
#
# GuardDuty, Security Hub and AWS Config run in every region in var.regions
# (the home region only when it is empty), using the per-resource region
# argument of AWS provider 6.x. Inspector and Access Analyzer run in the home
# region.
#
# Prerequisite: trusted access is enabled in the organization for
# guardduty.amazonaws.com, securityhub.amazonaws.com, inspector2.amazonaws.com
# and access-analyzer.amazonaws.com, plus config.amazonaws.com and
# member.org.stacksets.cloudformation.amazonaws.com when enable_config is true.
# The root module does this by default (aws_service_access_principals).
#
# Enrolment: by default the services auto-enable accounts that join the
# organization later. enable_central_enrollment also enrols every existing
# account (GuardDuty ALL, Security Hub central configuration, Inspector member
# associations).

data "aws_caller_identity" "security" {}
data "aws_partition" "current" {}

data "aws_region" "current" {
  lifecycle {
    postcondition {
      condition     = length(var.regions) == 0 || contains(var.regions, self.region)
      error_message = "regions must include the provider's region (the home region), where Inspector, Access Analyzer, the Security Hub finding aggregator and the Config aggregator live."
    }
  }
}

locals {
  security_account_id = data.aws_caller_identity.security.account_id
  partition           = data.aws_partition.current.partition
  home_region         = data.aws_region.current.region

  regions = length(var.regions) > 0 ? toset(var.regions) : toset([local.home_region])

  guardduty_regions   = var.enable_guardduty ? local.regions : toset([])
  securityhub_regions = var.enable_securityhub ? local.regions : toset([])
  # A missing bucket fails the precondition on the Config delegated
  # administrator; the empty set keeps the other Config resources quiet.
  config_regions = var.enable_config && var.config_delivery_bucket_name != null ? local.regions : toset([])

  central_enrollment = var.enable_central_enrollment

  # Central configuration manages Security Hub in the home region only; the
  # policy then applies to every linked region.
  securityhub_central            = var.enable_securityhub && local.central_enrollment
  securityhub_org_config_regions = local.securityhub_central ? toset([local.home_region]) : local.securityhub_regions

  # Under central configuration the policy enables Security Hub and the
  # standards in every account, including the management account.
  securityhub_management_regions = var.enable_securityhub_in_management && !local.securityhub_central ? local.securityhub_regions : toset([])
  config_management_regions      = var.config_include_management_account ? local.config_regions : toset([])

  securityhub_standards = local.securityhub_central ? {} : {
    for pair in setproduct(local.securityhub_regions, var.securityhub_standards) :
    "${pair[0]}/${pair[1]}" => { region = pair[0], standard = pair[1] }
  }

  securityhub_linked_regions = sort([for r in local.securityhub_regions : r if r != local.home_region])

  securityhub_policy_standard_arns = [
    for std in var.securityhub_standards : "arn:${local.partition}:securityhub:${local.home_region}::standards/${std}"
  ]

  # Inspector: every active member account except the security account itself
  # (the delegated administrator) and the management account. Read at plan
  # time from the organization; accounts that join later are auto-enabled.
  inspector_member_account_ids = var.enable_inspector && local.central_enrollment ? toset([
    for a in data.aws_organizations_organization.this[0].non_master_accounts :
    a.id if a.id != local.security_account_id && a.state == "ACTIVE"
  ]) : toset([])
}

# Organization root and accounts, for central enrolment only.
data "aws_organizations_organization" "this" {
  count    = local.central_enrollment ? 1 : 0
  provider = aws.management
}

# ---------------------------------------------------------------------------
# GuardDuty (every region in var.regions)
# ---------------------------------------------------------------------------

resource "aws_guardduty_detector" "security" {
  for_each = local.guardduty_regions

  region                       = each.key
  enable                       = true
  finding_publishing_frequency = var.guardduty_finding_publishing_frequency
  tags                         = var.tags
}

resource "aws_guardduty_organization_admin_account" "this" {
  for_each = local.guardduty_regions
  provider = aws.management

  region           = each.key
  admin_account_id = local.security_account_id

  depends_on = [aws_guardduty_detector.security]
}

resource "aws_guardduty_organization_configuration" "this" {
  for_each = local.guardduty_regions

  region                           = each.key
  detector_id                      = aws_guardduty_detector.security[each.key].id
  auto_enable_organization_members = local.central_enrollment ? "ALL" : "NEW"

  depends_on = [aws_guardduty_organization_admin_account.this]
}

# ---------------------------------------------------------------------------
# Security Hub (every region in var.regions)
# ---------------------------------------------------------------------------

resource "aws_securityhub_account" "management" {
  for_each = local.securityhub_management_regions
  provider = aws.management

  region                   = each.key
  enable_default_standards = false
}

resource "aws_securityhub_account" "security" {
  for_each = local.securityhub_regions

  region                   = each.key
  enable_default_standards = false
}

resource "aws_securityhub_organization_admin_account" "this" {
  for_each = local.securityhub_regions
  provider = aws.management

  region           = each.key
  admin_account_id = local.security_account_id

  depends_on = [aws_securityhub_account.security, aws_securityhub_account.management]
}

resource "aws_securityhub_organization_configuration" "this" {
  for_each = local.securityhub_org_config_regions

  region = each.key
  # Central configuration replaces auto-enable with the configuration policy.
  auto_enable           = !local.securityhub_central
  auto_enable_standards = local.securityhub_central ? "NONE" : "DEFAULT"

  organization_configuration {
    configuration_type = local.securityhub_central ? "CENTRAL" : "LOCAL"
  }

  # Central configuration needs the home region set by a finding aggregator.
  depends_on = [aws_securityhub_organization_admin_account.this, aws_securityhub_finding_aggregator.this]
}

# Central configuration: one policy, associated with the organization root, so
# every existing and future account gets Security Hub and the standards in
# every linked region.
resource "aws_securityhub_configuration_policy" "this" {
  count = local.securityhub_central ? 1 : 0

  name        = var.securityhub_configuration_policy_name
  description = "Security Hub and standards for every account (terraform-aws-dojo)."

  configuration_policy {
    service_enabled       = true
    enabled_standard_arns = local.securityhub_policy_standard_arns

    security_controls_configuration {
      # All controls on, including controls AWS adds later.
      disabled_control_identifiers = []
    }
  }

  depends_on = [aws_securityhub_organization_configuration.this]
}

resource "aws_securityhub_configuration_policy_association" "root" {
  count = local.securityhub_central ? 1 : 0

  target_id = data.aws_organizations_organization.this[0].roots[0].id
  policy_id = aws_securityhub_configuration_policy.this[0].id
}

resource "aws_securityhub_standards_subscription" "this" {
  for_each = local.securityhub_standards

  region        = each.value.region
  standards_arn = "arn:${local.partition}:securityhub:${each.value.region}::standards/${each.value.standard}"

  depends_on = [aws_securityhub_account.security]
}

# Brings findings from the other regions into the home region. Central
# configuration always needs it, since it sets the home region; with a single
# region it links no other region.
resource "aws_securityhub_finding_aggregator" "this" {
  count = local.securityhub_central || (var.enable_securityhub && var.enable_securityhub_finding_aggregator && length(local.securityhub_linked_regions) > 0) ? 1 : 0

  linking_mode      = length(local.securityhub_linked_regions) > 0 ? "SPECIFIED_REGIONS" : "NO_REGIONS"
  specified_regions = length(local.securityhub_linked_regions) > 0 ? local.securityhub_linked_regions : null

  depends_on = [aws_securityhub_account.security]
}

# ---------------------------------------------------------------------------
# Amazon Inspector (home region)
# ---------------------------------------------------------------------------

resource "aws_inspector2_delegated_admin_account" "this" {
  count    = var.enable_inspector ? 1 : 0
  provider = aws.management

  account_id = local.security_account_id
}

# Central enrolment: associate every existing member account with the
# delegated administrator, then activate scanning for it below.
resource "aws_inspector2_member_association" "this" {
  for_each = local.inspector_member_account_ids

  account_id = each.key

  depends_on = [aws_inspector2_delegated_admin_account.this]
}

resource "aws_inspector2_enabler" "security" {
  count = var.enable_inspector ? 1 : 0

  account_ids    = sort(concat([local.security_account_id], keys(aws_inspector2_member_association.this)))
  resource_types = var.inspector_resource_types

  depends_on = [aws_inspector2_delegated_admin_account.this, aws_inspector2_member_association.this]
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
# IAM Access Analyzer (home region)
# ---------------------------------------------------------------------------

# An organization analyzer needs the Access Analyzer service-linked role in the
# management account; without it CreateAnalyzer fails with ConflictException
# "Service Linked Role is not in the organizational management account".
#
# Created through the management provider the caller passes in, so it needs no
# AWS CLI or shell and works the same on HCP Terraform and Windows. The role is
# shared: if it already exists (created by the console or another tool), import
# it or set create_access_analyzer_service_linked_role = false, because
# creating it again fails with "has been taken in this account".
resource "aws_iam_service_linked_role" "access_analyzer" {
  count    = var.enable_access_analyzer && var.create_access_analyzer_service_linked_role ? 1 : 0
  provider = aws.management

  aws_service_name = "access-analyzer.amazonaws.com"
  description      = "Used by the IAM Access Analyzer organization analyzer (terraform-aws-dojo)."
  tags             = var.tags
}

resource "aws_organizations_delegated_administrator" "access_analyzer" {
  count    = var.enable_access_analyzer ? 1 : 0
  provider = aws.management

  account_id        = local.security_account_id
  service_principal = "access-analyzer.amazonaws.com"

  # Access Analyzer checks for the service-linked role when the delegation is
  # registered, so the role must exist first.
  depends_on = [aws_iam_service_linked_role.access_analyzer]
}

resource "aws_accessanalyzer_analyzer" "organization" {
  count = var.enable_access_analyzer ? 1 : 0

  analyzer_name = var.access_analyzer_name
  type          = "ORGANIZATION"
  tags          = var.tags

  depends_on = [aws_organizations_delegated_administrator.access_analyzer]
}

# ---------------------------------------------------------------------------
# AWS Config (opt in: enable_config)
#
# Member accounts: a service-managed CloudFormation StackSet from the
# management account deploys a recorder and delivery channel to every account
# under config_target_ids, in every region, and to accounts that join later.
# Management account: recorders created directly (StackSets with
# service-managed permissions never deploy to the management account).
# Security account: delegated administrator and an organization aggregator.
# ---------------------------------------------------------------------------

resource "aws_organizations_delegated_administrator" "config" {
  count    = var.enable_config ? 1 : 0
  provider = aws.management

  account_id        = local.security_account_id
  service_principal = "config.amazonaws.com"

  lifecycle {
    precondition {
      condition     = var.config_delivery_bucket_name != null
      error_message = "enable_config needs config_delivery_bucket_name (the log archive bucket, with enable_config_delivery = true in the logging module)."
    }
  }
}

data "aws_iam_policy_document" "config_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["config.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "config_aggregator" {
  count = length(local.config_regions) > 0 ? 1 : 0

  name               = "${var.config_name}-config-aggregator"
  assume_role_policy = data.aws_iam_policy_document.config_assume.json
  tags               = var.tags
}

resource "aws_iam_role_policy_attachment" "config_aggregator" {
  count = length(local.config_regions) > 0 ? 1 : 0

  role       = aws_iam_role.config_aggregator[0].name
  policy_arn = "arn:${local.partition}:iam::aws:policy/service-role/AWSConfigRoleForOrganizations"
}

resource "aws_config_configuration_aggregator" "organization" {
  # checkov:skip=CKV_AWS_121:Aggregates the regions in var.regions on purpose; other regions are blocked by the allowed_regions guardrail.
  count = length(local.config_regions) > 0 ? 1 : 0

  name = var.config_name
  tags = var.tags

  organization_aggregation_source {
    role_arn = aws_iam_role.config_aggregator[0].arn
    regions  = sort(tolist(local.config_regions))
  }

  depends_on = [
    aws_organizations_delegated_administrator.config,
    aws_iam_role_policy_attachment.config_aggregator,
  ]
}

# Management account recorders.
resource "aws_iam_role" "config_management" {
  count    = length(local.config_management_regions) > 0 ? 1 : 0
  provider = aws.management

  name               = "${var.config_name}-config-recorder"
  assume_role_policy = data.aws_iam_policy_document.config_assume.json
  tags               = var.tags
}

resource "aws_iam_role_policy_attachment" "config_management" {
  count    = length(local.config_management_regions) > 0 ? 1 : 0
  provider = aws.management

  role       = aws_iam_role.config_management[0].name
  policy_arn = "arn:${local.partition}:iam::aws:policy/service-role/AWS_ConfigRole"
}

resource "aws_config_configuration_recorder" "management" {
  # checkov:skip=CKV2_AWS_48:Records all supported resources; global resources are recorded once, in the home region, to avoid duplicate configuration items.
  for_each = local.config_management_regions
  provider = aws.management

  region   = each.key
  name     = var.config_name
  role_arn = aws_iam_role.config_management[0].arn

  recording_group {
    all_supported = true
    # Record IAM and other global resources once, in the home region.
    include_global_resource_types = each.key == local.home_region
  }

  depends_on = [aws_iam_role_policy_attachment.config_management]
}

resource "aws_config_delivery_channel" "management" {
  for_each = local.config_management_regions
  provider = aws.management

  region         = each.key
  name           = var.config_name
  s3_bucket_name = var.config_delivery_bucket_name
  s3_kms_key_arn = var.config_kms_key_arn

  snapshot_delivery_properties {
    delivery_frequency = var.config_delivery_frequency
  }

  depends_on = [aws_config_configuration_recorder.management]
}

resource "aws_config_configuration_recorder_status" "management" {
  for_each = local.config_management_regions
  provider = aws.management

  region     = each.key
  name       = aws_config_configuration_recorder.management[each.key].name
  is_enabled = true

  depends_on = [aws_config_delivery_channel.management]
}

# Member account recorders.
locals {
  config_template = {
    AWSTemplateFormatVersion = "2010-09-09"
    Description              = "AWS Config recorder and delivery channel (terraform-aws-dojo)."
    Conditions = {
      IsHomeRegion = { "Fn::Equals" = [{ Ref = "AWS::Region" }, local.home_region] }
    }
    Resources = {
      # One role per regional stack (CloudFormation generates a unique name),
      # so stacks in different regions never collide on a global IAM name.
      ConfigRole = {
        Type = "AWS::IAM::Role"
        Properties = {
          AssumeRolePolicyDocument = {
            Version = "2012-10-17"
            Statement = [{
              Effect    = "Allow"
              Principal = { Service = "config.amazonaws.com" }
              Action    = "sts:AssumeRole"
              Condition = { StringEquals = { "aws:SourceAccount" = { Ref = "AWS::AccountId" } } }
            }]
          }
          ManagedPolicyArns = [{ "Fn::Sub" = "arn:$${AWS::Partition}:iam::aws:policy/service-role/AWS_ConfigRole" }]
        }
      }
      ConfigurationRecorder = {
        Type = "AWS::Config::ConfigurationRecorder"
        Properties = {
          Name    = var.config_name
          RoleARN = { "Fn::GetAtt" = ["ConfigRole", "Arn"] }
          RecordingGroup = {
            AllSupported               = true
            IncludeGlobalResourceTypes = { "Fn::If" = ["IsHomeRegion", true, false] }
          }
        }
      }
      DeliveryChannel = {
        Type      = "AWS::Config::DeliveryChannel"
        DependsOn = "ConfigurationRecorder"
        Properties = merge(
          {
            Name                             = var.config_name
            S3BucketName                     = var.config_delivery_bucket_name
            ConfigSnapshotDeliveryProperties = { DeliveryFrequency = var.config_delivery_frequency }
          },
          var.config_kms_key_arn == null ? {} : { S3KmsKeyArn = var.config_kms_key_arn },
        )
      }
    }
  }
}

resource "aws_cloudformation_stack_set" "config" {
  count    = length(local.config_regions) > 0 && length(var.config_target_ids) > 0 ? 1 : 0
  provider = aws.management

  name             = "${var.config_name}-config-recorder"
  description      = "AWS Config recorder and delivery channel in member accounts (terraform-aws-dojo)."
  permission_model = "SERVICE_MANAGED"
  capabilities     = ["CAPABILITY_IAM"]
  template_body    = jsonencode(local.config_template)
  tags             = var.tags

  auto_deployment {
    enabled                          = true
    retain_stacks_on_account_removal = false
  }

  managed_execution {
    active = true
  }

  lifecycle {
    # Set by AWS for service-managed StackSets; would show as a diff forever.
    ignore_changes = [administration_role_arn]
  }
}

resource "aws_cloudformation_stack_set_instance" "config" {
  for_each = length(var.config_target_ids) > 0 ? local.config_regions : toset([])
  provider = aws.management

  stack_set_name            = aws_cloudformation_stack_set.config[0].name
  stack_set_instance_region = each.key

  deployment_targets {
    organizational_unit_ids = var.config_target_ids
  }

  operation_preferences {
    failure_tolerance_percentage = 10
    max_concurrent_percentage    = 25
  }
}
