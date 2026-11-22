# Requires Terraform >= 1.7 (mock_provider). Run with: terraform test
mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "222222222222" }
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
  mock_data "aws_organizations_organization" {
    defaults = { id = "o-exampleorg" }
  }
}

run "defaults_build_archive_and_trail" {
  command = plan

  module {
    source = "./modules/logging"
  }

  providers = {
    aws            = aws
    aws.management = aws.management
  }

  assert {
    condition     = aws_s3_bucket.this.bucket == "dojo-cloudtrail-222222222222-eu-west-1"
    error_message = "Bucket name should default to <prefix>-cloudtrail-<log account>-<region>."
  }

  assert {
    condition     = aws_s3_bucket.this.object_lock_enabled == true
    error_message = "The log archive bucket must have Object Lock enabled."
  }

  assert {
    condition     = one(aws_s3_bucket_object_lock_configuration.this.rule[0].default_retention).mode == "GOVERNANCE"
    error_message = "Default Object Lock mode should be GOVERNANCE."
  }

  assert {
    condition     = aws_kms_key.this.enable_key_rotation == true
    error_message = "The CMK must rotate."
  }

  assert {
    condition     = aws_cloudtrail.this[0].is_organization_trail && aws_cloudtrail.this[0].is_multi_region_trail && aws_cloudtrail.this[0].enable_log_file_validation
    error_message = "The trail must be an organization, multi-region trail with log file validation."
  }
}

run "archive_only" {
  command = plan

  module {
    source = "./modules/logging"
  }

  providers = {
    aws            = aws
    aws.management = aws.management
  }

  variables {
    create_trail = false
  }

  assert {
    condition     = length(aws_cloudtrail.this) == 0
    error_message = "create_trail = false should not create a trail."
  }
}

run "rejects_expiration_inside_retention" {
  command = plan

  module {
    source = "./modules/logging"
  }

  providers = {
    aws            = aws
    aws.management = aws.management
  }

  variables {
    object_lock_retention_days = 365
    expiration_days            = 30
  }

  expect_failures = [aws_s3_bucket.this]
}

run "rejects_unknown_lock_mode" {
  command = plan

  module {
    source = "./modules/logging"
  }

  providers = {
    aws            = aws
    aws.management = aws.management
  }

  variables {
    object_lock_mode = "LEGAL_HOLD"
  }

  expect_failures = [var.object_lock_mode]
}

run "config_delivery" {
  command = plan

  module {
    source = "./modules/logging"
  }

  providers = {
    aws            = aws
    aws.management = aws.management
  }

  variables {
    enable_config_delivery = true
  }

  assert {
    condition     = length([for st in data.aws_iam_policy_document.bucket.statement : st if st.sid == "AWSConfigBucketDelivery"]) == 1
    error_message = "enable_config_delivery should let AWS Config write to the bucket."
  }

  assert {
    condition     = length([for st in data.aws_iam_policy_document.kms.statement : st if st.sid == "AllowConfigDelivery"]) == 1
    error_message = "enable_config_delivery should let AWS Config use the CMK."
  }
}

run "no_config_delivery_by_default" {
  command = plan

  module {
    source = "./modules/logging"
  }

  providers = {
    aws            = aws
    aws.management = aws.management
  }

  assert {
    condition     = length([for st in data.aws_iam_policy_document.bucket.statement : st if st.sid == "AWSConfigBucketDelivery"]) == 0
    error_message = "AWS Config delivery should be off unless enabled."
  }
}
