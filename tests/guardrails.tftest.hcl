# Requires Terraform >= 1.7 (mock_provider). Run with: terraform test
mock_provider "aws" {
  # The mocked data source would otherwise return a random string, which the
  # aws_organizations_policy content validation rejects as invalid JSON.
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }

  # Used by the root module runs below.
  mock_data "aws_organizations_organization" {
    defaults = {
      roots = [{ id = "r-abcd", arn = "arn:aws:organizations::111111111111:root/o-exampleorg/r-abcd", name = "Root", policy_types = [] }]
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

# Root module: guardrail_targets defaults to [], so nothing is attached to the
# organization root unless the caller asks for it.
run "root_default_attaches_nothing" {
  command = plan

  variables {
    organizational_units = { sandbox = {} }
  }

  assert {
    condition     = length(module.guardrails) == 0
    error_message = "With the default guardrail_targets no SCPs may be created or attached."
  }

  expect_failures = [check.guardrail_targets]
}

run "root_sandbox_target_attaches_to_ou_only" {
  command = plan

  variables {
    organizational_units = { sandbox = {} }
    guardrail_targets    = ["sandbox"]
  }

  assert {
    condition     = length(module.guardrails) == 1 && length(module.guardrails[0].attached_to) == 1 && contains(keys(module.guardrails[0].attached_to), "sandbox")
    error_message = "guardrail_targets = [\"sandbox\"] should attach to the sandbox OU only."
  }
}
