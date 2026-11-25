# complete example

Every piece together: organization, trusted access and guardrails, the log archive and organization trail, the security services in three regions with AWS Config, Identity Center and an account baseline. Run it with credentials for the management account.

## Two stages

The logging, security and baseline modules need providers that assume a role in the log archive and security accounts. A provider cannot depend on an account ID that only exists after apply, so the example runs in two stages.

**Stage 1: organization and accounts.** Leave `log_archive_account_id` and `security_account_id` unset. Only `module.dojo` is planned.

```hcl
# stage1.auto.tfvars (do not commit real emails)
accounts = {
  log_archive = { name = "log-archive", email = "aws+log-archive@example.com", ou = "security" }
  security    = { name = "security", email = "aws+security@example.com", ou = "security" }
}
```

```bash
terraform apply
terraform output account_ids
```

Skip the `accounts` block if the two accounts already exist.

**Stage 2: landing zone.** Add the two IDs and apply again.

```hcl
log_archive_account_id = "111111111111"
security_account_id    = "222222222222"
```

## Before you apply

- **Existing organization trail.** If the organization already has an organization trail, a second one is billed as an additional copy of management events. Set `create_trail = false` to keep the old one, or remove the old one after the new trail delivers.
- **Identity Center region.** Identity Center lives in one region. If it is not `region`, set `identity_center_region`.
- **Existing Config recorders.** One recorder per account and region. Accounts that already record make their StackSet instances fail.
- **Regions.** Keep `security_regions` inside `allowed_regions`.


<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.5.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 6.39 |



## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_baseline_security"></a> [baseline\_security](#module\_baseline\_security) | ../../modules/account-baseline | n/a |
| <a name="module_dojo"></a> [dojo](#module\_dojo) | ../../ | n/a |
| <a name="module_identity"></a> [identity](#module\_identity) | ../../modules/identity | n/a |
| <a name="module_logging"></a> [logging](#module\_logging) | ../../modules/logging | n/a |
| <a name="module_security"></a> [security](#module\_security) | ../../modules/security | n/a |



## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_accounts"></a> [accounts](#input\_accounts) | Member accounts to create in stage 1, passed to the root module (for example log\_archive and security). Leave empty when they already exist. | ```map(object({ name = string email = string ou = optional(string) }))``` | `{}` | no |
| <a name="input_allowed_regions"></a> [allowed\_regions](#input\_allowed\_regions) | Regions in which actions stay allowed inside the guarded OU. | `list(string)` | ```[ "eu-west-1", "eu-central-1", "us-east-1" ]``` | no |
| <a name="input_create_trail"></a> [create\_trail](#input\_create\_trail) | Create the organization trail. Set false when the organization already has one you keep. | `bool` | `true` | no |
| <a name="input_enable_central_enrollment"></a> [enable\_central\_enrollment](#input\_enable\_central\_enrollment) | Enrol every existing account in GuardDuty, Security Hub (central configuration) and Inspector, not only accounts that join later. | `bool` | `false` | no |
| <a name="input_enable_config"></a> [enable\_config](#input\_enable\_config) | Turn on AWS Config in every account and region in security\_regions, delivering to the log archive. | `bool` | `true` | no |
| <a name="input_exempt_principal_arns"></a> [exempt\_principal\_arns](#input\_exempt\_principal\_arns) | Break-glass principals exempt from the guardrails. | `list(string)` | `[]` | no |
| <a name="input_identity_center_region"></a> [identity\_center\_region](#input\_identity\_center\_region) | Region where IAM Identity Center is enabled. null means var.region. | `string` | `null` | no |
| <a name="input_log_archive_account_id"></a> [log\_archive\_account\_id](#input\_log\_archive\_account\_id) | ID of the log archive account. null in stage 1; set it for stage 2. | `string` | `null` | no |
| <a name="input_region"></a> [region](#input\_region) | Home region. | `string` | `"eu-west-1"` | no |
| <a name="input_security_account_id"></a> [security\_account\_id](#input\_security\_account\_id) | ID of the security (audit) account. null in stage 1; set it for stage 2. | `string` | `null` | no |
| <a name="input_security_regions"></a> [security\_regions](#input\_security\_regions) | Regions for GuardDuty, Security Hub and AWS Config. Must include var.region. [] means var.region only. | `list(string)` | ```[ "eu-west-1", "eu-central-1", "us-east-1" ]``` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to every taggable resource. | `map(string)` | ```{ "ManagedBy": "terraform-aws-dojo" }``` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_account_ids"></a> [account\_ids](#output\_account\_ids) | Map of account key to account ID. Use these for log\_archive\_account\_id and security\_account\_id in stage 2. |
| <a name="output_log_archive_bucket"></a> [log\_archive\_bucket](#output\_log\_archive\_bucket) | Name of the log archive bucket (stage 2). |
| <a name="output_permission_set_arns"></a> [permission\_set\_arns](#output\_permission\_set\_arns) | Map of permission set name to ARN (stage 2). |
| <a name="output_security_services"></a> [security\_services](#output\_security\_services) | Security services managed in the security account (stage 2). |
| <a name="output_service_access_principals"></a> [service\_access\_principals](#output\_service\_access\_principals) | Service principals with trusted access enabled by the module. |
| <a name="output_trail_arn"></a> [trail\_arn](#output\_trail\_arn) | ARN of the organization trail (stage 2). |
<!-- END_TF_DOCS -->
