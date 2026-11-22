# Requires Terraform >= 1.7 (mock_provider). Run with: terraform test
mock_provider "aws" {
  mock_data "aws_organizations_organization" {
    defaults = {
      id                = "o-exampleorg"
      arn               = "arn:aws:organizations::111111111111:organization/o-exampleorg"
      master_account_id = "111111111111"
      roots = [
        {
          id           = "r-abcd"
          arn          = "arn:aws:organizations::111111111111:root/o-exampleorg/r-abcd"
          name         = "Root"
          policy_types = []
        }
      ]
    }
  }
}

run "nested_ous_are_planned" {
  command = plan

  module {
    source = "./modules/organization"
  }

  variables {
    organizational_units = {
      workloads = {}
      sandbox   = { parent = "workloads" }
    }
  }

  assert {
    condition     = length(aws_organizations_organizational_unit.top) == 1 && length(aws_organizations_organizational_unit.child) == 1
    error_message = "Expected one top-level OU and one child OU."
  }
}

run "rejects_unknown_parent" {
  command = plan

  module {
    source = "./modules/organization"
  }

  variables {
    organizational_units = {
      sandbox = { parent = "does-not-exist" }
    }
  }

  expect_failures = [var.organizational_units]
}

run "adopted_org_gets_trusted_access" {
  command = plan

  module {
    source = "./modules/organization"
  }

  variables {
    aws_service_access_principals = ["guardduty.amazonaws.com", "securityhub.amazonaws.com"]
  }

  assert {
    condition     = length(aws_organizations_aws_service_access.this) == 2 && aws_organizations_aws_service_access.this["guardduty.amazonaws.com"].service_principal == "guardduty.amazonaws.com"
    error_message = "An adopted organization should get trusted access for each principal."
  }
}

run "created_org_sets_principals_on_the_organization" {
  command = plan

  module {
    source = "./modules/organization"
  }

  variables {
    create_organization           = true
    aws_service_access_principals = ["guardduty.amazonaws.com"]
  }

  assert {
    condition     = length(aws_organizations_aws_service_access.this) == 0 && contains(aws_organizations_organization.this[0].aws_service_access_principals, "guardduty.amazonaws.com")
    error_message = "A created organization should carry the principals itself, not separate resources."
  }
}

run "rejects_bad_principal" {
  command = plan

  module {
    source = "./modules/organization"
  }

  variables {
    aws_service_access_principals = ["guardduty"]
  }

  expect_failures = [var.aws_service_access_principals]
}

run "root_default_enables_landing_zone_services" {
  command = plan

  variables {
    guardrails = { enabled = false }
  }

  assert {
    condition     = length(module.organization.service_access_principals) == 8 && contains(module.organization.service_access_principals, "config.amazonaws.com")
    error_message = "The root module should enable trusted access for every landing zone service by default."
  }
}
