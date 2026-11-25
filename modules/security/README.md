# security

GuardDuty, Security Hub, Amazon Inspector, IAM Access Analyzer and (opt in) AWS Config, administered from a delegated security account. Accounts that join the organization later are auto-enabled; set `enable_central_enrollment = true` to enrol every existing account as well. Needs two provider configurations: `aws` for the security account and `aws.management` for the management account. The `aws` provider's region is the home region. Requires AWS provider 6.39 or later.

```hcl
module "security" {
  source    = "nubeninja/dojo/aws//modules/security"
  providers = { aws = aws.security, aws.management = aws.management }

  # GuardDuty, Security Hub and Config in every listed region (must include
  # the home region). [] means the home region only.
  regions = ["eu-west-1", "eu-central-1", "us-east-1"]

  # AWS Config, so Security Hub controls (FSBP, CIS) produce results.
  enable_config               = true
  config_delivery_bucket_name = module.logging.bucket_name  # logging: enable_config_delivery = true
  config_kms_key_arn          = module.logging.kms_key_arn
  config_target_ids           = [module.dojo.root_id]       # root or OU IDs

  # Enrol every existing account, not only new ones (paid services in every
  # account, so off by default).
  enable_central_enrollment = true
}
```

| Service | Where |
| --- | --- |
| GuardDuty | every region in `regions`, delegated and auto-enabled for all members |
| Security Hub | every region in `regions`; findings aggregated into the home region |
| AWS Config (`enable_config`) | every region in `regions`: member accounts under `config_target_ids` through a service-managed CloudFormation StackSet (new accounts included), the management account directly, an organization aggregator in the security account |
| Inspector, Access Analyzer | home region |

Enrolment (`enable_central_enrollment`):

| Service | Off (default) | On |
| --- | --- | --- |
| GuardDuty | `auto_enable_organization_members = "NEW"`: accounts that join later | `"ALL"`: every existing and future member account |
| Security Hub | local configuration, auto-enable for new accounts, standards subscribed in the security account | central configuration: one configuration policy (Security Hub on, `securityhub_standards`, all controls) associated with the organization root from the home region, applied to every linked region; the finding aggregator is always created because it sets the home region |
| Inspector | auto-enable for new accounts | also associates every active member account (read from the organization at plan time) and activates `inspector_resource_types` for it |

Prerequisites: trusted access for `guardduty.amazonaws.com`, `securityhub.amazonaws.com`, `inspector2.amazonaws.com` and `access-analyzer.amazonaws.com`, plus `config.amazonaws.com` and `member.org.stacksets.cloudformation.amazonaws.com` for Config. The root module enables all of them by default (`aws_service_access_principals`).

Notes:
- Keep `regions` inside the guardrails `allowed_regions`, or the services cannot run there.
- An account can have only one Config recorder per region. If some accounts already record (for example set up by hand), their StackSet instances fail; remove the old recorder or leave those accounts out of `config_target_ids`.
- The organization analyzer needs the Access Analyzer service-linked role in the management account. The module creates it with the `aws.management` provider (no AWS CLI, so it works on HCP Terraform and Windows). If the role already exists, import it, or set `create_access_analyzer_service_linked_role = false`:

  ```hcl
  import {
    to = module.security.aws_iam_service_linked_role.access_analyzer[0]
    id = "arn:aws:iam::<management-account-id>:role/aws-service-role/access-analyzer.amazonaws.com/AWSServiceRoleForAccessAnalyzer"
  }
  ```

  A managed role is deleted when the module is destroyed. Service-linked roles are shared, so use `false` if other tools rely on it.
- Central enrolment does not enrol the management account in Inspector; activate it there separately if you need it. Under central configuration the Security Hub policy covers the management account, so `enable_securityhub_in_management` has no effect.
- Switching an existing deployment to central configuration replaces the per-account standards subscriptions with the policy. Plan first and read the diff.
- AWS Config bills per configuration item recorded and per rule evaluation, which is why it is off by default.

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
| <a name="provider_aws.management"></a> [aws.management](#provider\_aws.management) | >= 6.39 |



## Resources

| Name | Type |
|------|------|
| [aws_accessanalyzer_analyzer.organization](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/accessanalyzer_analyzer) | resource |
| [aws_cloudformation_stack_set.config](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudformation_stack_set) | resource |
| [aws_cloudformation_stack_set_instance.config](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudformation_stack_set_instance) | resource |
| [aws_config_configuration_aggregator.organization](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/config_configuration_aggregator) | resource |
| [aws_config_configuration_recorder.management](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/config_configuration_recorder) | resource |
| [aws_config_configuration_recorder_status.management](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/config_configuration_recorder_status) | resource |
| [aws_config_delivery_channel.management](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/config_delivery_channel) | resource |
| [aws_guardduty_detector.security](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/guardduty_detector) | resource |
| [aws_guardduty_organization_admin_account.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/guardduty_organization_admin_account) | resource |
| [aws_guardduty_organization_configuration.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/guardduty_organization_configuration) | resource |
| [aws_iam_role.config_aggregator](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role.config_management](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy_attachment.config_aggregator](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_role_policy_attachment.config_management](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_service_linked_role.access_analyzer](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_service_linked_role) | resource |
| [aws_inspector2_delegated_admin_account.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/inspector2_delegated_admin_account) | resource |
| [aws_inspector2_enabler.security](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/inspector2_enabler) | resource |
| [aws_inspector2_member_association.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/inspector2_member_association) | resource |
| [aws_inspector2_organization_configuration.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/inspector2_organization_configuration) | resource |
| [aws_organizations_delegated_administrator.access_analyzer](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/organizations_delegated_administrator) | resource |
| [aws_organizations_delegated_administrator.config](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/organizations_delegated_administrator) | resource |
| [aws_securityhub_account.management](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/securityhub_account) | resource |
| [aws_securityhub_account.security](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/securityhub_account) | resource |
| [aws_securityhub_configuration_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/securityhub_configuration_policy) | resource |
| [aws_securityhub_configuration_policy_association.root](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/securityhub_configuration_policy_association) | resource |
| [aws_securityhub_finding_aggregator.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/securityhub_finding_aggregator) | resource |
| [aws_securityhub_organization_admin_account.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/securityhub_organization_admin_account) | resource |
| [aws_securityhub_organization_configuration.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/securityhub_organization_configuration) | resource |
| [aws_securityhub_standards_subscription.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/securityhub_standards_subscription) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_access_analyzer_name"></a> [access\_analyzer\_name](#input\_access\_analyzer\_name) | Name of the organization analyzer. | `string` | `"dojo-organization"` | no |
| <a name="input_config_delivery_bucket_name"></a> [config\_delivery\_bucket\_name](#input\_config\_delivery\_bucket\_name) | Bucket that receives AWS Config snapshots and history, normally the logging module's bucket\_name (with enable\_config\_delivery = true). Required when enable\_config is true. | `string` | `null` | no |
| <a name="input_config_delivery_frequency"></a> [config\_delivery\_frequency](#input\_config\_delivery\_frequency) | How often AWS Config delivers configuration snapshots. | `string` | `"TwentyFour_Hours"` | no |
| <a name="input_config_include_management_account"></a> [config\_include\_management\_account](#input\_config\_include\_management\_account) | Create AWS Config recorders in the management account too (StackSets never deploy there). | `bool` | `true` | no |
| <a name="input_config_kms_key_arn"></a> [config\_kms\_key\_arn](#input\_config\_kms\_key\_arn) | KMS key that encrypts AWS Config deliveries, normally the logging module's kms\_key\_arn. null uses the bucket's default encryption. | `string` | `null` | no |
| <a name="input_config_name"></a> [config\_name](#input\_config\_name) | Name of the AWS Config recorder, delivery channel and aggregator, and prefix of the IAM roles and StackSet. | `string` | `"dojo"` | no |
| <a name="input_config_target_ids"></a> [config\_target\_ids](#input\_config\_target\_ids) | Organization root ID or OU IDs whose member accounts get an AWS Config recorder through the StackSet, including accounts that join later. [] skips member accounts. | `list(string)` | `[]` | no |
| <a name="input_create_access_analyzer_service_linked_role"></a> [create\_access\_analyzer\_service\_linked\_role](#input\_create\_access\_analyzer\_service\_linked\_role) | Create the IAM Access Analyzer service-linked role in the management account, which the organization analyzer needs. Set false when the role already exists and you do not want to import it (module.<name>.aws\_iam\_service\_linked\_role.access\_analyzer[0]). | `bool` | `true` | no |
| <a name="input_enable_access_analyzer"></a> [enable\_access\_analyzer](#input\_enable\_access\_analyzer) | Delegate IAM Access Analyzer to the security account and create an organization analyzer. | `bool` | `true` | no |
| <a name="input_enable_central_enrollment"></a> [enable\_central\_enrollment](#input\_enable\_central\_enrollment) | Enrol every existing account in the organization, not only accounts that join later. GuardDuty auto-enables ALL members, Security Hub switches to central configuration (a configuration policy associated with the organization root, managed from the security account in the home region), and Inspector associates and activates every active member account. Off by default because it turns on paid services in every account. | `bool` | `false` | no |
| <a name="input_enable_config"></a> [enable\_config](#input\_enable\_config) | Turn on AWS Config: recorders in member accounts (CloudFormation StackSet to config\_target\_ids) and in the management account, delivery to the log archive bucket, and an organization aggregator in the security account. Security Hub controls need Config to produce results. Costs money per recorded configuration item. | `bool` | `false` | no |
| <a name="input_enable_guardduty"></a> [enable\_guardduty](#input\_enable\_guardduty) | Delegate GuardDuty to the security account and auto-enable it for every account in the organization. | `bool` | `true` | no |
| <a name="input_enable_inspector"></a> [enable\_inspector](#input\_enable\_inspector) | Delegate Amazon Inspector to the security account and auto-enable it for every account in the organization. | `bool` | `true` | no |
| <a name="input_enable_securityhub"></a> [enable\_securityhub](#input\_enable\_securityhub) | Delegate Security Hub to the security account and auto-enable it for every account in the organization. | `bool` | `true` | no |
| <a name="input_enable_securityhub_finding_aggregator"></a> [enable\_securityhub\_finding\_aggregator](#input\_enable\_securityhub\_finding\_aggregator) | Aggregate Security Hub findings from the other regions in regions into the home region. | `bool` | `true` | no |
| <a name="input_enable_securityhub_in_management"></a> [enable\_securityhub\_in\_management](#input\_enable\_securityhub\_in\_management) | Enable Security Hub in the management account as well, so findings about it reach the security account. | `bool` | `true` | no |
| <a name="input_guardduty_finding_publishing_frequency"></a> [guardduty\_finding\_publishing\_frequency](#input\_guardduty\_finding\_publishing\_frequency) | How often GuardDuty publishes updated findings. | `string` | `"FIFTEEN_MINUTES"` | no |
| <a name="input_inspector_resource_types"></a> [inspector\_resource\_types](#input\_inspector\_resource\_types) | Resource types Amazon Inspector scans. Valid values: EC2, ECR, LAMBDA, LAMBDA\_CODE. | `list(string)` | ```[ "EC2", "ECR", "LAMBDA" ]``` | no |
| <a name="input_regions"></a> [regions](#input\_regions) | Regions for GuardDuty, Security Hub and AWS Config. [] means the provider's region only. When set, it must include the provider's region (the home region). Keep it inside the guardrails allowed\_regions. | `list(string)` | `[]` | no |
| <a name="input_securityhub_configuration_policy_name"></a> [securityhub\_configuration\_policy\_name](#input\_securityhub\_configuration\_policy\_name) | Name of the Security Hub central configuration policy. Only used when enable\_central\_enrollment is true. | `string` | `"dojo"` | no |
| <a name="input_securityhub_standards"></a> [securityhub\_standards](#input\_securityhub\_standards) | Security Hub standards to subscribe the security account to, as the part of the standards ARN after "standards/". | `list(string)` | ```[ "aws-foundational-security-best-practices/v/1.0.0", "cis-aws-foundations-benchmark/v/3.0.0" ]``` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to every taggable resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_access_analyzer_arn"></a> [access\_analyzer\_arn](#output\_access\_analyzer\_arn) | ARN of the organization analyzer, or null when disabled. |
| <a name="output_central_enrollment"></a> [central\_enrollment](#output\_central\_enrollment) | Whether every existing account is enrolled (enable\_central\_enrollment). |
| <a name="output_config_aggregator_arn"></a> [config\_aggregator\_arn](#output\_config\_aggregator\_arn) | ARN of the organization AWS Config aggregator, or null when enable\_config is false. |
| <a name="output_enabled_services"></a> [enabled\_services](#output\_enabled\_services) | Names of the security services this module manages. |
| <a name="output_guardduty_detector_id"></a> [guardduty\_detector\_id](#output\_guardduty\_detector\_id) | GuardDuty detector ID in the security account's home region, or null when disabled. |
| <a name="output_guardduty_detector_ids"></a> [guardduty\_detector\_ids](#output\_guardduty\_detector\_ids) | Map of region to GuardDuty detector ID in the security account. |
| <a name="output_inspector_member_account_ids"></a> [inspector\_member\_account\_ids](#output\_inspector\_member\_account\_ids) | Member accounts associated with the Inspector delegated administrator by central enrolment. |
| <a name="output_regions"></a> [regions](#output\_regions) | Regions where GuardDuty, Security Hub and AWS Config are managed. |
| <a name="output_security_account_id"></a> [security\_account\_id](#output\_security\_account\_id) | ID of the delegated administrator (security) account. |
| <a name="output_securityhub_configuration_policy_id"></a> [securityhub\_configuration\_policy\_id](#output\_securityhub\_configuration\_policy\_id) | ID of the Security Hub central configuration policy, or null when enable\_central\_enrollment is false. |
| <a name="output_securityhub_standards_arns"></a> [securityhub\_standards\_arns](#output\_securityhub\_standards\_arns) | ARNs of the Security Hub standards the security account is subscribed to, across all regions. Under central enrolment, the standards in the configuration policy (home region ARNs). |
<!-- END_TF_DOCS -->
