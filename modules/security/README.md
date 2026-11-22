# security

GuardDuty, Security Hub, Amazon Inspector and IAM Access Analyzer, administered from a delegated security account and auto-enabled for every member account. Regional: call once per region. Needs two provider configurations: `aws` for the security account and `aws.management` for the management account. Requires AWS provider 6.0 or later.

```hcl
module "security" {
  source    = "nubeninja/dojo/aws//modules/security"
  providers = { aws = aws.security, aws.management = aws.management }
}
```

Trusted access for `guardduty.amazonaws.com`, `securityhub.amazonaws.com`, `inspector2.amazonaws.com` and `access-analyzer.amazonaws.com` must be enabled in the organization.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.5.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 6.0 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_aws"></a> [aws](#provider\_aws) | >= 6.0 |
| <a name="provider_aws.management"></a> [aws.management](#provider\_aws.management) | >= 6.0 |



## Resources

| Name | Type |
|------|------|
| [aws_accessanalyzer_analyzer.organization](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/accessanalyzer_analyzer) | resource |
| [aws_guardduty_detector.security](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/guardduty_detector) | resource |
| [aws_guardduty_organization_admin_account.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/guardduty_organization_admin_account) | resource |
| [aws_guardduty_organization_configuration.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/guardduty_organization_configuration) | resource |
| [aws_inspector2_delegated_admin_account.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/inspector2_delegated_admin_account) | resource |
| [aws_inspector2_enabler.security](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/inspector2_enabler) | resource |
| [aws_inspector2_organization_configuration.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/inspector2_organization_configuration) | resource |
| [aws_organizations_delegated_administrator.access_analyzer](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/organizations_delegated_administrator) | resource |
| [aws_securityhub_account.management](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/securityhub_account) | resource |
| [aws_securityhub_account.security](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/securityhub_account) | resource |
| [aws_securityhub_organization_admin_account.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/securityhub_organization_admin_account) | resource |
| [aws_securityhub_organization_configuration.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/securityhub_organization_configuration) | resource |
| [aws_securityhub_standards_subscription.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/securityhub_standards_subscription) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_access_analyzer_name"></a> [access\_analyzer\_name](#input\_access\_analyzer\_name) | Name of the organization analyzer. | `string` | `"dojo-organization"` | no |
| <a name="input_enable_access_analyzer"></a> [enable\_access\_analyzer](#input\_enable\_access\_analyzer) | Delegate IAM Access Analyzer to the security account and create an organization analyzer. | `bool` | `true` | no |
| <a name="input_enable_guardduty"></a> [enable\_guardduty](#input\_enable\_guardduty) | Delegate GuardDuty to the security account and auto-enable it for every account in the organization. | `bool` | `true` | no |
| <a name="input_enable_inspector"></a> [enable\_inspector](#input\_enable\_inspector) | Delegate Amazon Inspector to the security account and auto-enable it for every account in the organization. | `bool` | `true` | no |
| <a name="input_enable_securityhub"></a> [enable\_securityhub](#input\_enable\_securityhub) | Delegate Security Hub to the security account and auto-enable it for every account in the organization. | `bool` | `true` | no |
| <a name="input_enable_securityhub_in_management"></a> [enable\_securityhub\_in\_management](#input\_enable\_securityhub\_in\_management) | Enable Security Hub in the management account as well, so findings about it reach the security account. | `bool` | `true` | no |
| <a name="input_guardduty_finding_publishing_frequency"></a> [guardduty\_finding\_publishing\_frequency](#input\_guardduty\_finding\_publishing\_frequency) | How often GuardDuty publishes updated findings. | `string` | `"FIFTEEN_MINUTES"` | no |
| <a name="input_inspector_resource_types"></a> [inspector\_resource\_types](#input\_inspector\_resource\_types) | Resource types Amazon Inspector scans. Valid values: EC2, ECR, LAMBDA, LAMBDA\_CODE. | `list(string)` | ```[ "EC2", "ECR", "LAMBDA" ]``` | no |
| <a name="input_securityhub_standards"></a> [securityhub\_standards](#input\_securityhub\_standards) | Security Hub standards to subscribe the security account to, as the part of the standards ARN after "standards/". | `list(string)` | ```[ "aws-foundational-security-best-practices/v/1.0.0", "cis-aws-foundations-benchmark/v/3.0.0" ]``` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to every taggable resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_access_analyzer_arn"></a> [access\_analyzer\_arn](#output\_access\_analyzer\_arn) | ARN of the organization analyzer, or null when disabled. |
| <a name="output_enabled_services"></a> [enabled\_services](#output\_enabled\_services) | Names of the security services this module manages. |
| <a name="output_guardduty_detector_id"></a> [guardduty\_detector\_id](#output\_guardduty\_detector\_id) | GuardDuty detector ID in the security account, or null when disabled. |
| <a name="output_security_account_id"></a> [security\_account\_id](#output\_security\_account\_id) | ID of the delegated administrator (security) account. |
| <a name="output_securityhub_standards_arns"></a> [securityhub\_standards\_arns](#output\_securityhub\_standards\_arns) | ARNs of the Security Hub standards the security account is subscribed to. |
<!-- END_TF_DOCS -->
