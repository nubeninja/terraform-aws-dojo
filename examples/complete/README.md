# complete example

Every piece together: organization and guardrails, the log archive and organization trail, the security services, Identity Center and an account baseline. Needs an existing log archive account and security account, and credentials for the management account.


<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.5.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 5.60 |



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
| <a name="input_log_archive_account_id"></a> [log\_archive\_account\_id](#input\_log\_archive\_account\_id) | ID of the existing log archive account. | `string` | n/a | yes |
| <a name="input_security_account_id"></a> [security\_account\_id](#input\_security\_account\_id) | ID of the existing security (audit) account. | `string` | n/a | yes |
| <a name="input_allowed_regions"></a> [allowed\_regions](#input\_allowed\_regions) | Regions in which actions stay allowed inside the guarded OU. | `list(string)` | ```[ "eu-west-1", "eu-central-1", "us-east-1" ]``` | no |
| <a name="input_exempt_principal_arns"></a> [exempt\_principal\_arns](#input\_exempt\_principal\_arns) | Break-glass principals exempt from the guardrails. | `list(string)` | `[]` | no |
| <a name="input_region"></a> [region](#input\_region) | Home region. | `string` | `"eu-west-1"` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to every taggable resource. | `map(string)` | ```{ "ManagedBy": "terraform-aws-dojo" }``` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_log_archive_bucket"></a> [log\_archive\_bucket](#output\_log\_archive\_bucket) | n/a |
| <a name="output_permission_set_arns"></a> [permission\_set\_arns](#output\_permission\_set\_arns) | n/a |
| <a name="output_security_services"></a> [security\_services](#output\_security\_services) | n/a |
| <a name="output_trail_arn"></a> [trail\_arn](#output\_trail\_arn) | n/a |
<!-- END_TF_DOCS -->
