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
