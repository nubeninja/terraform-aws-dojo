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

  securityhub_management_regions = var.enable_securityhub_in_management ? local.securityhub_regions : toset([])
  config_management_regions      = var.config_include_management_account ? local.config_regions : toset([])

  securityhub_standards = {
    for pair in setproduct(local.securityhub_regions, var.securityhub_standards) :
    "${pair[0]}/${pair[1]}" => { region = pair[0], standard = pair[1] }
  }

  securityhub_linked_regions = sort([for r in local.securityhub_regions : r if r != local.home_region])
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
  auto_enable_organization_members = "ALL"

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
  for_each = local.securityhub_regions

  region                = each.key
  auto_enable           = true
  auto_enable_standards = "DEFAULT"

  depends_on = [aws_securityhub_organization_admin_account.this]
}

resource "aws_securityhub_standards_subscription" "this" {
  for_each = local.securityhub_standards

  region        = each.value.region
  standards_arn = "arn:${local.partition}:securityhub:${each.value.region}::standards/${each.value.standard}"

  depends_on = [aws_securityhub_account.security]
}

# Brings findings from the other regions into the home region.
resource "aws_securityhub_finding_aggregator" "this" {
  count = var.enable_securityhub && var.enable_securityhub_finding_aggregator && length(local.securityhub_linked_regions) > 0 ? 1 : 0

  linking_mode      = "SPECIFIED_REGIONS"
  specified_regions = local.securityhub_linked_regions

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
# IAM Access Analyzer (home region)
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
