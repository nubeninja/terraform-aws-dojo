# Requires Terraform >= 1.7 (mock_provider). Run with: terraform test
mock_provider "aws" {
  mock_data "aws_ssoadmin_instances" {
    defaults = {
      arns               = ["arn:aws:sso:::instance/ssoins-example"]
      identity_store_ids = ["d-example"]
    }
  }
  # Group IDs are validated as UUIDs; the mock would otherwise be random text.
  mock_data "aws_identitystore_group" {
    defaults = { group_id = "a1b2c3d4-e5f6-7890-abcd-ef1234567890" }
  }
}

run "permission_sets_groups_and_assignments" {
  command = plan

  module {
    source = "./modules/identity"
  }

  variables {
    permission_sets = {
      Admin    = { managed_policy_arns = ["arn:aws:iam::aws:policy/AdministratorAccess"], session_duration = "PT1H" }
      ReadOnly = { managed_policy_arns = ["arn:aws:iam::aws:policy/ReadOnlyAccess"] }
    }
    groups = {
      platform-admins = {}
    }
    account_assignments = [
      { permission_set = "Admin", group = "platform-admins", account_id = "123456789012" },
      { permission_set = "ReadOnly", group = "scim-auditors", account_id = "123456789012" },
    ]
  }

  assert {
    condition     = length(aws_ssoadmin_permission_set.this) == 2 && length(aws_ssoadmin_managed_policy_attachment.this) == 2
    error_message = "Expected two permission sets with one managed policy each."
  }

  assert {
    condition     = length(data.aws_identitystore_group.existing) == 1 && contains(keys(data.aws_identitystore_group.existing), "scim-auditors")
    error_message = "Groups not created by the module should be looked up by display name."
  }

  assert {
    condition     = length(aws_ssoadmin_account_assignment.this) == 2
    error_message = "Expected two account assignments."
  }
}

run "rejects_unknown_permission_set" {
  command = plan

  module {
    source = "./modules/identity"
  }

  variables {
    groups = { platform-admins = {} }
    account_assignments = [
      { permission_set = "Missing", group = "platform-admins", account_id = "123456789012" },
    ]
  }

  expect_failures = [aws_ssoadmin_account_assignment.this]
}

run "rejects_long_session" {
  command = plan

  module {
    source = "./modules/identity"
  }

  variables {
    permission_sets = { Admin = { session_duration = "PT24H" } }
  }

  expect_failures = [var.permission_sets]
}
