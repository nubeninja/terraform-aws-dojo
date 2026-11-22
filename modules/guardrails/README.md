# guardrails

The SCP guardrail library. Statements are grouped into at most three SCPs (core, hardening, region) so a target stays under the AWS limit of five. SCPs never apply to the management account. See [docs/compliance-mapping.md](../../docs/compliance-mapping.md) for framework references.

```hcl
module "guardrails" {
  source = "nubeninja/dojo/aws//modules/guardrails"

  targets = { sandbox = "ou-abcd-12345678" }
}
```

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
| [aws_organizations_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/organizations_policy) | resource |
| [aws_organizations_policy_attachment.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/organizations_policy_attachment) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_targets"></a> [targets](#input\_targets) | Where to attach the SCPs, as a map of a static label to a root or OU ID (for example { root = "r-abcd" }). Keys must be known at plan time; values may be computed. | `map(string)` | n/a | yes |
| <a name="input_allowed_regions"></a> [allowed\_regions](#input\_allowed\_regions) | Regions in which actions are allowed. An empty list disables the region restriction. Include us-east-1 if you use CloudFront or ACM for CloudFront. | `list(string)` | `[]` | no |
| <a name="input_deny_disable_s3_public_access_block"></a> [deny\_disable\_s3\_public\_access\_block](#input\_deny\_disable\_s3\_public\_access\_block) | Deny changing the account-level S3 Block Public Access settings. | `bool` | `true` | no |
| <a name="input_deny_disable_security_services"></a> [deny\_disable\_security\_services](#input\_deny\_disable\_security\_services) | Deny stopping or deleting CloudTrail, AWS Config, GuardDuty, Security Hub and IAM Access Analyzer. | `bool` | `true` | no |
| <a name="input_deny_iam_users"></a> [deny\_iam\_users](#input\_deny\_iam\_users) | Deny creating IAM users, access keys and console login profiles. Use SSO instead. | `bool` | `true` | no |
| <a name="input_deny_leave_organization"></a> [deny\_leave\_organization](#input\_deny\_leave\_organization) | Deny organizations:LeaveOrganization. | `bool` | `true` | no |
| <a name="input_deny_root_user"></a> [deny\_root\_user](#input\_deny\_root\_user) | Deny all actions by the root user of member accounts. | `bool` | `true` | no |
| <a name="input_exempt_principal_arns"></a> [exempt\_principal\_arns](#input\_exempt\_principal\_arns) | IAM principal ARN patterns exempted from every guardrail (for example a break-glass role). Supports wildcards. | `list(string)` | `[]` | no |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Prefix for the SCP names. | `string` | `"dojo"` | no |
| <a name="input_region_restriction_exempt_actions"></a> [region\_restriction\_exempt\_actions](#input\_region\_restriction\_exempt\_actions) | Actions exempt from the region restriction (global services). Review this list for your environment. | `list(string)` | ```[ "aws-marketplace-management:*", "aws-marketplace:*", "aws-portal:*", "budgets:*", "ce:*", "cloudfront:*", "cur:*", "directconnect:*", "ec2:DescribeRegions", "ec2:DescribeTransitGateways", "ec2:DescribeVpnGateways", "fms:*", "globalaccelerator:*", "health:*", "iam:*", "networkmanager:*", "organizations:*", "pricing:*", "route53:*", "route53domains:*", "route53-recovery-cluster:*", "route53-recovery-control-config:*", "route53-recovery-readiness:*", "s3:GetAccountPublic*", "s3:ListAllMyBuckets", "s3:ListMultiRegionAccessPoints", "s3:PutAccountPublic*", "shield:*", "sts:*", "support:*", "trustedadvisor:*", "waf-regional:*", "waf:*", "wafv2:*", "wellarchitected:*" ]``` | no |
| <a name="input_require_imdsv2"></a> [require\_imdsv2](#input\_require\_imdsv2) | Deny launching EC2 instances that do not require IMDSv2. | `bool` | `true` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to the SCPs. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_attached_to"></a> [attached\_to](#output\_attached\_to) | Map of target label to the target ID the SCPs are attached to. |
| <a name="output_enabled_guardrails"></a> [enabled\_guardrails](#output\_enabled\_guardrails) | Names of the guardrails that are enabled. |
| <a name="output_policy_arns"></a> [policy\_arns](#output\_policy\_arns) | Map of policy group to SCP ARN. |
| <a name="output_policy_ids"></a> [policy\_ids](#output\_policy\_ids) | Map of policy group (core, hardening, region) to SCP ID. |
<!-- END_TF_DOCS -->
