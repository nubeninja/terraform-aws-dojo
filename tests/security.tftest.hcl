# Requires Terraform >= 1.7 (mock_provider). Run with: terraform test
mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "333333333333" }
  }
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
  mock_data "aws_region" {
    defaults = { id = "eu-west-1", name = "eu-west-1" }
  }
}

mock_provider "aws" {
  alias = "management"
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
    condition     = aws_guardduty_organization_admin_account.this[0].admin_account_id == "333333333333"
    error_message = "GuardDuty should be delegated to the security account."
  }

  assert {
    condition     = aws_securityhub_organization_admin_account.this[0].admin_account_id == "333333333333"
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
