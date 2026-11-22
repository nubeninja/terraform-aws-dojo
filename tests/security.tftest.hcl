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
    condition     = length(aws_securityhub_finding_aggregator.this) == 0
    error_message = "A single region needs no finding aggregator."
  }

  assert {
    condition     = length(aws_config_configuration_aggregator.organization) == 0 && length(aws_cloudformation_stack_set.config) == 0
    error_message = "AWS Config should be off by default."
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
