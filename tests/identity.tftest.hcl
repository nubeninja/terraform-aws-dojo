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
    account_assignments = {
      platform-admin = { permission_set = "Admin", group = "platform-admins", account_id = "123456789012" }
      scim-readonly  = { permission_set = "ReadOnly", group = "scim-auditors", account_id = "123456789012" }
    }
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
    condition     = length(aws_ssoadmin_account_assignment.this) == 2 && contains(keys(aws_ssoadmin_account_assignment.this), "platform-admin")
    error_message = "Expected two account assignments keyed by their static labels."
  }
}

run "rejects_unknown_permission_set" {
  command = plan

  module {
    source = "./modules/identity"
  }

  variables {
    groups = { platform-admins = {} }
    account_assignments = {
      missing = { permission_set = "Missing", group = "platform-admins", account_id = "123456789012" }
    }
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

# Regression: account IDs that are only known after apply (for example
# module.dojo.account_ids in the same run) used to fail with "Invalid for_each
# argument" because they were part of the for_each key.
run "account_id_known_only_after_apply" {
  command = plan

  module {
    source = "./tests/fixtures/identity_new_account"
  }

  assert {
    condition     = length(module.identity.permission_set_arns) == 1
    error_message = "The identity module should plan with an account ID that is unknown until apply."
  }
}

run "identity_center_region" {
  command = plan

  module {
    source = "./modules/identity"
  }

  variables {
    identity_center_region = "us-east-1"
    permission_sets        = { Admin = {} }
  }

  assert {
    condition     = aws_ssoadmin_permission_set.this["Admin"].region == "us-east-1"
    error_message = "identity_center_region should be passed to Identity Center resources."
  }
}

run "fails_clearly_without_instance" {
  command = plan

  module {
    source = "./modules/identity"
  }

  override_data {
    target = data.aws_ssoadmin_instances.this
    values = {
      arns               = []
      identity_store_ids = []
    }
  }

  expect_failures = [data.aws_ssoadmin_instances.this]
}
