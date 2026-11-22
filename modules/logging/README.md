# logging

Central log archive and organization CloudTrail. The log archive bucket uses S3 Object Lock and a KMS customer managed key; the trail is created in the management account. Needs two provider configurations: `aws` for the log archive account and `aws.management` for the management account. Requires AWS provider 6.0 or later.

```hcl
module "logging" {
  source    = "nubeninja/dojo/aws//modules/logging"
  providers = { aws = aws.log_archive, aws.management = aws.management }
}
```

Object Lock makes log objects undeletable until retention ends (in COMPLIANCE mode, by anyone). Start with the default GOVERNANCE mode. Trusted access for `cloudtrail.amazonaws.com` must be enabled in the organization.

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
| [aws_cloudtrail.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudtrail) | resource |
| [aws_kms_alias.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_alias) | resource |
| [aws_kms_key.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_key) | resource |
| [aws_s3_bucket.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket) | resource |
| [aws_s3_bucket_lifecycle_configuration.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_lifecycle_configuration) | resource |
| [aws_s3_bucket_logging.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_logging) | resource |
| [aws_s3_bucket_object_lock_configuration.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_object_lock_configuration) | resource |
| [aws_s3_bucket_ownership_controls.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_ownership_controls) | resource |
| [aws_s3_bucket_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_policy) | resource |
| [aws_s3_bucket_public_access_block.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_public_access_block) | resource |
| [aws_s3_bucket_server_side_encryption_configuration.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_server_side_encryption_configuration) | resource |
| [aws_s3_bucket_versioning.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_versioning) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_access_log_bucket"></a> [access\_log\_bucket](#input\_access\_log\_bucket) | Name of an existing bucket that receives S3 server access logs for the log archive bucket. null disables access logging. | `string` | `null` | no |
| <a name="input_bucket_name"></a> [bucket\_name](#input\_bucket\_name) | Name of the log archive bucket. Defaults to <name\_prefix>-cloudtrail-<log archive account ID>-<region>. | `string` | `null` | no |
| <a name="input_create_trail"></a> [create\_trail](#input\_create\_trail) | Create the organization CloudTrail in the management account. Set false to only build the log archive. | `bool` | `true` | no |
| <a name="input_expiration_days"></a> [expiration\_days](#input\_expiration\_days) | Expire log objects after this many days. null keeps them forever. Must be longer than object\_lock\_retention\_days. | `number` | `null` | no |
| <a name="input_kms_key_deletion_window_days"></a> [kms\_key\_deletion\_window\_days](#input\_kms\_key\_deletion\_window\_days) | Waiting period before the CMK is deleted after it is scheduled for deletion. | `number` | `30` | no |
| <a name="input_log_reader_principal_arns"></a> [log\_reader\_principal\_arns](#input\_log\_reader\_principal\_arns) | IAM principal ARNs (for example a security tooling role in the audit account) allowed to read and decrypt the logs. | `list(string)` | `[]` | no |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Prefix for resource names. | `string` | `"dojo"` | no |
| <a name="input_object_lock_mode"></a> [object\_lock\_mode](#input\_object\_lock\_mode) | Default S3 Object Lock mode for log objects. GOVERNANCE lets principals with s3:BypassGovernanceRetention remove objects; COMPLIANCE cannot be shortened or removed by anyone, including the root user, until retention ends. | `string` | `"GOVERNANCE"` | no |
| <a name="input_object_lock_retention_days"></a> [object\_lock\_retention\_days](#input\_object\_lock\_retention\_days) | Default Object Lock retention for each log object, in days. | `number` | `365` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to every taggable resource. | `map(string)` | `{}` | no |
| <a name="input_trail_name"></a> [trail\_name](#input\_trail\_name) | Name of the organization trail. | `string` | `"dojo-org-trail"` | no |
| <a name="input_transition_to_glacier_days"></a> [transition\_to\_glacier\_days](#input\_transition\_to\_glacier\_days) | Move log objects to S3 Glacier Flexible Retrieval after this many days. null keeps them in S3 Standard. | `number` | `90` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_bucket_arn"></a> [bucket\_arn](#output\_bucket\_arn) | ARN of the log archive bucket. |
| <a name="output_bucket_name"></a> [bucket\_name](#output\_bucket\_name) | Name of the log archive bucket. |
| <a name="output_kms_key_arn"></a> [kms\_key\_arn](#output\_kms\_key\_arn) | ARN of the CMK that encrypts the logs. |
| <a name="output_trail_arn"></a> [trail\_arn](#output\_trail\_arn) | ARN of the organization trail, or null when create\_trail is false. |
<!-- END_TF_DOCS -->
