# Requires Terraform >= 1.7 (mock_provider). Run with: terraform test
mock_provider "aws" {}

run "defaults_enable_every_control" {
  command = plan

  module {
    source = "./modules/account-baseline"
  }

  assert {
    condition     = length(output.enabled_controls) == 6
    error_message = "Every baseline control should be on by default."
  }

  assert {
    condition     = aws_ec2_instance_metadata_defaults.this[0].http_tokens == "required"
    error_message = "IMDSv2 should be required by default."
  }

  assert {
    condition     = length(aws_iam_account_alias.this) == 0 && length(aws_ebs_default_kms_key.this) == 0
    error_message = "Alias and EBS CMK are opt-in."
  }
}

run "secondary_region_skips_global_settings" {
  command = plan

  module {
    source = "./modules/account-baseline"
  }

  variables {
    s3_block_public_access = false
    password_policy        = { enabled = false }
  }

  assert {
    condition     = length(aws_iam_account_password_policy.this) == 0 && length(aws_s3_account_public_access_block.this) == 0
    error_message = "Global settings should be skippable for extra regions."
  }
}

run "rejects_short_passwords" {
  command = plan

  module {
    source = "./modules/account-baseline"
  }

  variables {
    password_policy = { minimum_password_length = 8 }
  }

  expect_failures = [var.password_policy]
}
