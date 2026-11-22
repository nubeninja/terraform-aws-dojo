# Test fixture: wires an account ID that is unknown until apply into the
# identity module, the way module.dojo.account_ids does in a real root module.
terraform {
  required_version = ">= 1.7.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.39"
    }
  }
}

resource "aws_organizations_account" "security" {
  name  = "security"
  email = "security@example.com"
}

module "identity" {
  source = "../../../modules/identity"

  permission_sets = { Admin = {} }
  groups          = { platform-admins = {} }

  account_assignments = {
    security-admins = { permission_set = "Admin", group = "platform-admins", account_id = aws_organizations_account.security.id }
  }
}
