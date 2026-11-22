# account-baseline

Secure defaults for one member account: S3 Block Public Access, EBS default encryption, public sharing blocks for EBS snapshots and AMIs, IMDSv2 by default and a CIS-aligned password policy. Call once per account; the EBS, AMI and IMDS settings are regional, so call once per region and turn the global settings off on the extra calls.

```hcl
module "baseline" {
  source    = "nubeninja/dojo/aws//modules/account-baseline"
  providers = { aws = aws.workload }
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
| [aws_ebs_default_kms_key.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ebs_default_kms_key) | resource |
| [aws_ebs_encryption_by_default.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ebs_encryption_by_default) | resource |
| [aws_ebs_snapshot_block_public_access.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ebs_snapshot_block_public_access) | resource |
| [aws_ec2_image_block_public_access.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_image_block_public_access) | resource |
| [aws_ec2_instance_metadata_defaults.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_instance_metadata_defaults) | resource |
| [aws_iam_account_alias.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_account_alias) | resource |
| [aws_iam_account_password_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_account_password_policy) | resource |
| [aws_s3_account_public_access_block.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_account_public_access_block) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_account_alias"></a> [account\_alias](#input\_account\_alias) | IAM account alias. null leaves it unset. | `string` | `null` | no |
| <a name="input_block_public_amis"></a> [block\_public\_amis](#input\_block\_public\_amis) | Block new public sharing of AMIs in this region. | `bool` | `true` | no |
| <a name="input_block_public_ebs_snapshots"></a> [block\_public\_ebs\_snapshots](#input\_block\_public\_ebs\_snapshots) | Block public sharing of EBS snapshots in this region. | `bool` | `true` | no |
| <a name="input_ebs_default_kms_key_arn"></a> [ebs\_default\_kms\_key\_arn](#input\_ebs\_default\_kms\_key\_arn) | Customer managed KMS key for default EBS encryption. null uses the AWS managed key aws/ebs. | `string` | `null` | no |
| <a name="input_ebs_encryption_by_default"></a> [ebs\_encryption\_by\_default](#input\_ebs\_encryption\_by\_default) | Encrypt new EBS volumes and snapshot copies by default in this region. | `bool` | `true` | no |
| <a name="input_password_policy"></a> [password\_policy](#input\_password\_policy) | IAM password policy. Matters only where IAM users exist; set enabled = false to leave the account default. Upper, lower, number and symbol characters are always required. | ```object({ enabled = optional(bool, true) minimum_password_length = optional(number, 14) allow_users_to_change_password = optional(bool, true) max_password_age = optional(number, 90) password_reuse_prevention = optional(number, 24) })``` | `{}` | no |
| <a name="input_require_imdsv2_by_default"></a> [require\_imdsv2\_by\_default](#input\_require\_imdsv2\_by\_default) | Set the account default for new EC2 instances to require IMDSv2 in this region. | `bool` | `true` | no |
| <a name="input_s3_block_public_access"></a> [s3\_block\_public\_access](#input\_s3\_block\_public\_access) | Turn on all four account-level S3 Block Public Access settings. | `bool` | `true` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_enabled_controls"></a> [enabled\_controls](#output\_enabled\_controls) | Names of the baseline controls this module manages. |
<!-- END_TF_DOCS -->
