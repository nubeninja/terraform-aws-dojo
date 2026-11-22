# identity

IAM Identity Center permission sets, groups and account assignments. Run with credentials for the management account or the Identity Center delegated administrator. IAM Identity Center must already be enabled (a one-time console step).

```hcl
module "identity" {
  source = "nubeninja/dojo/aws//modules/identity"

  permission_sets = {
    ReadOnly = { managed_policy_arns = ["arn:aws:iam::aws:policy/ReadOnlyAccess"] }
  }
  groups = { auditors = {} }
  # Keys are static labels. account_id may be computed, for example
  # module.dojo.account_ids["security"] in the same run.
  account_assignments = {
    auditors-readonly = { permission_set = "ReadOnly", group = "auditors", account_id = "123456789012" }
  }
}
```

Identity Center has one home region per organization. Run the module with a provider in that region, or set `identity_center_region`. In any other region the module stops with "No IAM Identity Center instance found in this region".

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
| [aws_identitystore_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/identitystore_group) | resource |
| [aws_ssoadmin_account_assignment.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_account_assignment) | resource |
| [aws_ssoadmin_managed_policy_attachment.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_managed_policy_attachment) | resource |
| [aws_ssoadmin_permission_set.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_permission_set) | resource |
| [aws_ssoadmin_permission_set_inline_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_permission_set_inline_policy) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_account_assignments"></a> [account\_assignments](#input\_account\_assignments) | Grants of a permission set to a group in an account, keyed by a static label you choose (for example "security-admins"). The key must be known at plan time; account\_id may be computed, for example module.dojo.account\_ids["security"] in the same run. group is a key of groups or the display name of an existing group (for example one synced by SCIM). | ```map(object({ permission_set = string group = string account_id = string }))``` | `{}` | no |
| <a name="input_groups"></a> [groups](#input\_groups) | Identity Store groups to create, keyed by display name. Leave empty when groups come from an external identity provider through SCIM. | ```map(object({ description = optional(string) }))``` | `{}` | no |
| <a name="input_identity_center_region"></a> [identity\_center\_region](#input\_identity\_center\_region) | Region where IAM Identity Center is enabled. null uses the provider's region. Identity Center has a single home region per organization; resources looked up or created in any other region fail. | `string` | `null` | no |
| <a name="input_permission_sets"></a> [permission\_sets](#input\_permission\_sets) | IAM Identity Center permission sets keyed by name. managed\_policy\_arns are AWS or customer managed policy ARNs; inline\_policy is a JSON policy document. | ```map(object({ description = optional(string) session_duration = optional(string, "PT4H") relay_state = optional(string) managed_policy_arns = optional(list(string), []) inline_policy = optional(string) tags = optional(map(string), {}) }))``` | `{}` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to every taggable resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_group_ids"></a> [group\_ids](#output\_group\_ids) | Map of group display name to group ID, for groups created or looked up by this module. |
| <a name="output_identity_store_id"></a> [identity\_store\_id](#output\_identity\_store\_id) | ID of the Identity Store. |
| <a name="output_instance_arn"></a> [instance\_arn](#output\_instance\_arn) | ARN of the IAM Identity Center instance. |
| <a name="output_permission_set_arns"></a> [permission\_set\_arns](#output\_permission\_set\_arns) | Map of permission set name to ARN. |
<!-- END_TF_DOCS -->
