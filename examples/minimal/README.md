# minimal example

Adopts an existing organization, creates a few OUs and attaches the guardrails to a sandbox OU only. Run with credentials for the management account of a test organization.


<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.5.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 6.39 |



## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_dojo"></a> [dojo](#module\_dojo) | ../../ | n/a |



## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_allowed_regions"></a> [allowed\_regions](#input\_allowed\_regions) | Regions in which actions stay allowed inside the guarded OU. | `list(string)` | ```[ "eu-west-1", "eu-central-1", "us-east-1" ]``` | no |
| <a name="input_exempt_principal_arns"></a> [exempt\_principal\_arns](#input\_exempt\_principal\_arns) | Break-glass principals exempt from the guardrails, for example arn:aws:iam::*:role/aws-reserved/sso.amazonaws.com/*/AWSReservedSSO\_Admin\_*. | `list(string)` | `[]` | no |
| <a name="input_region"></a> [region](#input\_region) | Region for the AWS provider. | `string` | `"eu-west-1"` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_enabled_guardrails"></a> [enabled\_guardrails](#output\_enabled\_guardrails) | n/a |
| <a name="output_guardrail_policy_ids"></a> [guardrail\_policy\_ids](#output\_guardrail\_policy\_ids) | n/a |
| <a name="output_organizational_unit_ids"></a> [organizational\_unit\_ids](#output\_organizational\_unit\_ids) | n/a |
<!-- END_TF_DOCS -->
