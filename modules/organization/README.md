# organization

Adopts or creates the AWS Organization, builds up to two levels of organizational units and creates member accounts. Used by the root module; use it directly if you only need this part.

```hcl
module "organization" {
  source = "nubeninja/dojo/aws//modules/organization"

  organizational_units = {
    security  = {}
    workloads = {}
    sandbox   = { parent = "workloads" }
  }
}
```

`aws_service_access_principals` enables trusted access in both modes: on the organization resource when `create_organization = true`, and one `aws_organizations_aws_service_access` per principal on an adopted organization. Principals enabled outside the list are left alone. Removing a principal from the list (or the module) disables trusted access for it; to stop managing one without disabling it, use a `removed` block with `destroy = false` (Terraform 1.7+).

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.5.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 6.39 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_aws"></a> [aws](#provider\_aws) | >= 6.39 |



## Resources

| Name | Type |
|------|------|
| [aws_organizations_account.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/organizations_account) | resource |
| [aws_organizations_aws_service_access.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/organizations_aws_service_access) | resource |
| [aws_organizations_organization.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/organizations_organization) | resource |
| [aws_organizations_organizational_unit.child](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/organizations_organizational_unit) | resource |
| [aws_organizations_organizational_unit.top](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/organizations_organizational_unit) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_accounts"></a> [accounts](#input\_accounts) | Member accounts to create, keyed by a stable identifier. ou is the key of an entry in organizational\_units; leave null to place the account directly under the root. | ```map(object({ name = string email = string ou = optional(string) role_name = optional(string, "OrganizationAccountAccessRole") iam_user_access_to_billing = optional(string, "DENY") close_on_deletion = optional(bool, false) tags = optional(map(string), {}) }))``` | `{}` | no |
| <a name="input_aws_service_access_principals"></a> [aws\_service\_access\_principals](#input\_aws\_service\_access\_principals) | AWS service principals to enable trusted access for (for example cloudtrail.amazonaws.com). Set on the organization resource when create\_organization is true, and enabled one by one on the existing organization when it is false. Principals enabled outside this list are left alone. | `list(string)` | `[]` | no |
| <a name="input_create_organization"></a> [create\_organization](#input\_create\_organization) | Create the AWS Organization. Leave false to adopt an existing organization (the default). When false, the SCP policy type must already be enabled on the organization root. | `bool` | `false` | no |
| <a name="input_enabled_policy_types"></a> [enabled\_policy\_types](#input\_enabled\_policy\_types) | Organization policy types to enable on the root. Only used when create\_organization is true. | `list(string)` | ```[ "SERVICE_CONTROL_POLICY" ]``` | no |
| <a name="input_feature_set"></a> [feature\_set](#input\_feature\_set) | Organization feature set. Only used when create\_organization is true. SCPs require ALL. | `string` | `"ALL"` | no |
| <a name="input_organizational_units"></a> [organizational\_units](#input\_organizational\_units) | Organizational units keyed by name. Set parent to the key of a top-level OU to create a child OU (two levels supported). Leave parent null for a top-level OU. | ```map(object({ parent = optional(string) tags = optional(map(string), {}) }))``` | `{}` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to every taggable resource. Per-resource tags are merged on top. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_account_arns"></a> [account\_arns](#output\_account\_arns) | Map of account key to account ARN. |
| <a name="output_account_ids"></a> [account\_ids](#output\_account\_ids) | Map of account key to account ID. |
| <a name="output_management_account_id"></a> [management\_account\_id](#output\_management\_account\_id) | ID of the management account. |
| <a name="output_organization_arn"></a> [organization\_arn](#output\_organization\_arn) | ARN of the AWS Organization. |
| <a name="output_organization_id"></a> [organization\_id](#output\_organization\_id) | ID of the AWS Organization. |
| <a name="output_organizational_unit_ids"></a> [organizational\_unit\_ids](#output\_organizational\_unit\_ids) | Map of OU key to OU ID. |
| <a name="output_root_id"></a> [root\_id](#output\_root\_id) | ID of the organization root. |
| <a name="output_service_access_principals"></a> [service\_access\_principals](#output\_service\_access\_principals) | Service principals this module enables trusted access for. |
<!-- END_TF_DOCS -->
