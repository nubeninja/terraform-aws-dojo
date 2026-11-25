# Requires Terraform >= 1.7 (mock_provider). Run with: terraform test
mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "333333333333" }
  }
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
  mock_data "aws_region" {
    defaults = { region = "eu-west-1" }
  }
  mock_data "aws_iam_policy_document" {
    defaults = { json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" }
  }
}

mock_provider "aws" {
  alias = "management"

  mock_data "aws_caller_identity" {
    defaults = { account_id = "111111111111" }
  }

  # Read only by central enrolment. 333333333333 is the security account.
  mock_data "aws_organizations_organization" {
    defaults = {
      roots = [{ id = "r-abcd", arn = "arn:aws:organizations::111111111111:root/o-exampleorg/r-abcd", name = "Root", policy_types = [] }]
      non_master_accounts = [
        { id = "333333333333", arn = "arn:aws:organizations::111111111111:account/o-exampleorg/333333333333", email = "security@example.com", name = "security", status = "ACTIVE", state = "ACTIVE", joined_method = "CREATED", joined_timestamp = "2026-01-01T00:00:00Z" },
        { id = "444444444444", arn = "arn:aws:organizations::111111111111:account/o-exampleorg/444444444444", email = "workload@example.com", name = "workload", status = "ACTIVE", state = "ACTIVE", joined_method = "INVITED", joined_timestamp = "2026-01-01T00:00:00Z" },
        { id = "555555555555", arn = "arn:aws:organizations::111111111111:account/o-exampleorg/555555555555", email = "closed@example.com", name = "closed", status = "SUSPENDED", state = "SUSPENDED", joined_method = "CREATED", joined_timestamp = "2026-01-01T00:00:00Z" },
      ]
    }
  }
}

run "defaults_delegate_every_service" {
  command = plan

  module {
    source = "./modules/security"
  }

  providers = {
    aws            = aws
    aws.management = aws.management
  }

  assert {
    condition     = length(output.enabled_services) == 4
    error_message = "All four security services should be on by default."
  }

  assert {
    condition     = aws_guardduty_organization_admin_account.this["eu-west-1"].admin_account_id == "333333333333"
    error_message = "GuardDuty should be delegated to the security account."
  }

  assert {
    condition     = aws_securityhub_organization_admin_account.this["eu-west-1"].admin_account_id == "333333333333"
    error_message = "Security Hub should be delegated to the security account."
  }

  assert {
    condition     = contains(output.securityhub_standards_arns, "arn:aws:securityhub:eu-west-1::standards/aws-foundational-security-best-practices/v/1.0.0")
    error_message = "The security account should subscribe to AWS FSBP."
  }

  assert {
    condition     = aws_accessanalyzer_analyzer.organization[0].type == "ORGANIZATION"
    error_message = "The analyzer must have organization scope."
  }

  assert {
    condition     = aws_iam_service_linked_role.access_analyzer[0].aws_service_name == "access-analyzer.amazonaws.com"
    error_message = "The Access Analyzer service-linked role should be created through the provider, not a shell command."
  }

  assert {
    condition     = length(aws_securityhub_finding_aggregator.this) == 0
    error_message = "A single region needs no finding aggregator."
  }

  assert {
    condition     = length(aws_config_configuration_aggregator.organization) == 0 && length(aws_cloudformation_stack_set.config) == 0
    error_message = "AWS Config should be off by default."
  }
  assert {
    condition     = aws_guardduty_organization_configuration.this["eu-west-1"].auto_enable_organization_members == "NEW" && length(aws_securityhub_configuration_policy.this) == 0 && length(aws_inspector2_member_association.this) == 0
    error_message = "Without enable_central_enrollment only accounts that join later are enrolled."
  }

  assert {
    condition     = aws_securityhub_organization_configuration.this["eu-west-1"].organization_configuration[0].configuration_type == "LOCAL"
    error_message = "Security Hub should stay in local configuration by default."
  }
}

run "opt_out_of_inspector" {
  command = plan

  module {
    source = "./modules/security"
  }

  providers = {
    aws            = aws
    aws.management = aws.management
  }

  variables {
    enable_inspector = false
  }

  assert {
    condition     = length(aws_inspector2_delegated_admin_account.this) == 0 && !contains(output.enabled_services, "inspector")
    error_message = "enable_inspector = false should remove Inspector."
  }
}

run "rejects_unknown_inspector_type" {
  command = plan

  module {
    source = "./modules/security"
  }

  providers = {
    aws            = aws
    aws.management = aws.management
  }

  variables {
    inspector_resource_types = ["EC2", "S3"]
  }

  expect_failures = [var.inspector_resource_types]
}

run "multi_region_guardduty_and_securityhub" {
  command = plan

  module {
    source = "./modules/security"
  }

  providers = {
    aws            = aws
    aws.management = aws.management
  }

  variables {
    regions = ["eu-west-1", "eu-central-1", "us-east-1"]
  }

  assert {
    condition     = length(aws_guardduty_detector.security) == 3 && aws_guardduty_detector.security["us-east-1"].region == "us-east-1"
    error_message = "GuardDuty should have a detector in every region."
  }

  assert {
    condition     = length(aws_guardduty_organization_admin_account.this) == 3 && length(aws_securityhub_organization_admin_account.this) == 3
    error_message = "GuardDuty and Security Hub should be delegated in every region."
  }

  assert {
    condition     = length(aws_securityhub_standards_subscription.this) == 6 && contains(output.securityhub_standards_arns, "arn:aws:securityhub:us-east-1::standards/aws-foundational-security-best-practices/v/1.0.0")
    error_message = "Every region should subscribe to every standard."
  }

  assert {
    condition     = aws_securityhub_finding_aggregator.this[0].specified_regions == toset(["eu-central-1", "us-east-1"])
    error_message = "The home region should aggregate findings from the other regions."
  }

  assert {
    condition     = length(aws_inspector2_enabler.security) == 1
    error_message = "Inspector stays in the home region."
  }
}

run "regions_must_include_home_region" {
  command = plan

  module {
    source = "./modules/security"
  }

  providers = {
    aws            = aws
    aws.management = aws.management
  }

  variables {
    regions = ["us-east-1"]
  }

  expect_failures = [data.aws_region.current]
}

run "config_org_wide" {
  command = plan

  module {
    source = "./modules/security"
  }

  providers = {
    aws            = aws
    aws.management = aws.management
  }

  variables {
    regions                     = ["eu-west-1", "us-east-1"]
    enable_config               = true
    config_delivery_bucket_name = "dojo-cloudtrail-222222222222-eu-west-1"
    config_kms_key_arn          = "arn:aws:kms:eu-west-1:222222222222:key/11111111-2222-3333-4444-555555555555"
    config_target_ids           = ["r-abcd"]
  }

  assert {
    condition     = aws_organizations_delegated_administrator.config[0].service_principal == "config.amazonaws.com" && aws_organizations_delegated_administrator.config[0].account_id == "333333333333"
    error_message = "Config should be delegated to the security account."
  }

  assert {
    condition     = aws_cloudformation_stack_set.config[0].permission_model == "SERVICE_MANAGED" && aws_cloudformation_stack_set.config[0].auto_deployment[0].enabled
    error_message = "Member accounts should get Config through a service-managed StackSet with auto deployment."
  }

  assert {
    condition     = length(aws_cloudformation_stack_set_instance.config) == 2 && aws_cloudformation_stack_set_instance.config["us-east-1"].stack_set_instance_region == "us-east-1"
    error_message = "The StackSet should deploy to every region."
  }

  assert {
    condition     = length(aws_config_configuration_recorder.management) == 2
    error_message = "The management account should get a recorder in every region."
  }

  assert {
    condition     = aws_config_configuration_recorder.management["eu-west-1"].recording_group[0].include_global_resource_types && !aws_config_configuration_recorder.management["us-east-1"].recording_group[0].include_global_resource_types
    error_message = "Global resources should be recorded in the home region only."
  }

  assert {
    condition     = aws_config_delivery_channel.management["eu-west-1"].s3_bucket_name == "dojo-cloudtrail-222222222222-eu-west-1"
    error_message = "Config should deliver to the log archive bucket."
  }

  assert {
    condition     = aws_config_configuration_aggregator.organization[0].organization_aggregation_source[0].regions == tolist(["eu-west-1", "us-east-1"])
    error_message = "The aggregator should cover every Config region."
  }

  assert {
    condition     = contains(output.enabled_services, "config")
    error_message = "config should be listed as enabled."
  }
}

run "config_requires_bucket" {
  command = plan

  module {
    source = "./modules/security"
  }

  providers = {
    aws            = aws
    aws.management = aws.management
  }

  variables {
    enable_config = true
  }

  expect_failures = [aws_organizations_delegated_administrator.config]
}

run "central_enrollment_covers_existing_accounts" {
  command = plan

  module {
    source = "./modules/security"
  }

  providers = {
    aws            = aws
    aws.management = aws.management
  }

  variables {
    regions                   = ["eu-west-1", "us-east-1"]
    enable_central_enrollment = true
  }

  assert {
    condition     = alltrue([for r in ["eu-west-1", "us-east-1"] : aws_guardduty_organization_configuration.this[r].auto_enable_organization_members == "ALL"])
    error_message = "GuardDuty should enrol ALL accounts in every region."
  }

  assert {
    condition     = length(aws_securityhub_organization_configuration.this) == 1 && aws_securityhub_organization_configuration.this["eu-west-1"].organization_configuration[0].configuration_type == "CENTRAL" && !aws_securityhub_organization_configuration.this["eu-west-1"].auto_enable
    error_message = "Security Hub should use central configuration, set in the home region only."
  }

  assert {
    condition     = aws_securityhub_configuration_policy.this[0].configuration_policy[0].service_enabled && contains(aws_securityhub_configuration_policy.this[0].configuration_policy[0].enabled_standard_arns, "arn:aws:securityhub:eu-west-1::standards/aws-foundational-security-best-practices/v/1.0.0")
    error_message = "The configuration policy should enable Security Hub and FSBP."
  }

  assert {
    condition     = aws_securityhub_configuration_policy_association.root[0].target_id == "r-abcd"
    error_message = "The configuration policy should be associated with the organization root."
  }

  assert {
    condition     = length(aws_securityhub_finding_aggregator.this) == 1 && length(aws_securityhub_standards_subscription.this) == 0 && length(aws_securityhub_account.management) == 0
    error_message = "Central configuration needs the aggregator and replaces per-account standards subscriptions."
  }

  assert {
    condition     = output.inspector_member_account_ids == tolist(["444444444444"])
    error_message = "Inspector should associate active members only, not the security account or suspended accounts."
  }

  assert {
    condition     = contains(aws_inspector2_enabler.security[0].account_ids, "444444444444") && contains(aws_inspector2_enabler.security[0].account_ids, "333333333333")
    error_message = "Inspector should activate scanning for the security account and every associated member."
  }
}

run "central_enrollment_single_region_sets_home_region" {
  command = plan

  module {
    source = "./modules/security"
  }

  providers = {
    aws            = aws
    aws.management = aws.management
  }

  variables {
    enable_central_enrollment = true
  }

  assert {
    condition     = aws_securityhub_finding_aggregator.this[0].linking_mode == "NO_REGIONS"
    error_message = "With one region, central configuration still needs a finding aggregator that links no regions."
  }
}

run "existing_access_analyzer_role_is_not_created" {
  command = plan

  module {
    source = "./modules/security"
  }

  providers = {
    aws            = aws
    aws.management = aws.management
  }

  variables {
    create_access_analyzer_service_linked_role = false
  }

  assert {
    condition     = length(aws_iam_service_linked_role.access_analyzer) == 0 && length(aws_accessanalyzer_analyzer.organization) == 1
    error_message = "With an existing role the module should skip it and still create the analyzer."
  }
}
