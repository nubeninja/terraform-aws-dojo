# Requires Terraform >= 1.7 (mock_provider). Run with: terraform test
mock_provider "aws" {
  # The mocked data source would otherwise return a random string, which the
  # aws_organizations_policy content validation rejects as invalid JSON.
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

run "defaults_create_core_and_hardening" {
  command = plan

  module {
    source = "./modules/guardrails"
  }

  variables {
    targets = { root = "r-abcd" }
  }

  assert {
    condition     = length(output.policy_ids) == 2
    error_message = "Defaults should create the core and hardening policies only."
  }

  assert {
    condition     = !contains(output.enabled_guardrails, "restrict_regions")
    error_message = "Region restriction must be off when allowed_regions is empty."
  }
}

run "allowed_regions_adds_region_policy" {
  command = plan

  module {
    source = "./modules/guardrails"
  }

  variables {
    targets         = { root = "r-abcd" }
    allowed_regions = ["eu-west-1"]
  }

  assert {
    condition     = length(output.policy_ids) == 3
    error_message = "Setting allowed_regions should add the region policy."
  }
}

run "opt_out_removes_group" {
  command = plan

  module {
    source = "./modules/guardrails"
  }

  variables {
    targets        = { root = "r-abcd" }
    require_imdsv2 = false
    deny_iam_users = false
  }

  assert {
    condition     = length(output.policy_ids) == 1
    error_message = "Disabling both hardening guardrails should drop that policy."
  }
}

run "rejects_invalid_region" {
  command = plan

  module {
    source = "./modules/guardrails"
  }

  variables {
    targets         = { root = "r-abcd" }
    allowed_regions = ["not-a-region"]
  }

  expect_failures = [var.allowed_regions]
}
