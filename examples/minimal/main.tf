terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.39"
    }
  }
}

# Use credentials for the MANAGEMENT account of your AWS Organization.
provider "aws" {
  region = var.region
}

module "dojo" {
  source = "../../" # use: source = "nubeninja/dojo/aws" once published

  # Adopt the existing organization. Set to true only for a brand new one.
  create_organization = false

  organizational_units = {
    security  = {}
    workloads = {}
    sandbox   = { parent = "workloads" }
  }

  # Example account (needs a unique email address). Uncomment to create it.
  # accounts = {
  #   sandbox-1 = {
  #     name  = "dojo-sandbox-1"
  #     email = "aws+dojo-sandbox-1@example.com"
  #     ou    = "sandbox"
  #   }
  # }

  guardrails = {
    allowed_regions       = var.allowed_regions
    exempt_principal_arns = var.exempt_principal_arns
  }

  # Attach to the sandbox OU only while testing. Do NOT start with "root".
  guardrail_targets = ["sandbox"]

  tags = {
    ManagedBy = "terraform-aws-dojo"
  }
}
