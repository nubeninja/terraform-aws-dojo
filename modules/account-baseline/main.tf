# Secure defaults for a single member account.
#
# Call once per account with a provider for that account. The EBS, AMI and
# IMDS settings are regional: call once per region you use (set
# password_policy.enabled = false and account_alias = null on the extra
# regions so the global settings are managed only once).

resource "aws_s3_account_public_access_block" "this" {
  count = var.s3_block_public_access ? 1 : 0

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_ebs_encryption_by_default" "this" {
  count = var.ebs_encryption_by_default ? 1 : 0

  enabled = true
}

resource "aws_ebs_default_kms_key" "this" {
  count = var.ebs_encryption_by_default && var.ebs_default_kms_key_arn != null ? 1 : 0

  key_arn = var.ebs_default_kms_key_arn
}

resource "aws_ebs_snapshot_block_public_access" "this" {
  count = var.block_public_ebs_snapshots ? 1 : 0

  state = "block-all-sharing"
}

resource "aws_ec2_image_block_public_access" "this" {
  count = var.block_public_amis ? 1 : 0

  state = "block-new-sharing"
}

resource "aws_ec2_instance_metadata_defaults" "this" {
  count = var.require_imdsv2_by_default ? 1 : 0

  http_tokens                 = "required"
  http_put_response_hop_limit = 2
}

resource "aws_iam_account_password_policy" "this" {
  # checkov:skip=CKV_AWS_9:max_password_age comes from var.password_policy (default 90) and validation caps it at 90 days; checkov cannot resolve optional() object defaults.
  count = var.password_policy.enabled ? 1 : 0

  minimum_password_length        = var.password_policy.minimum_password_length
  require_lowercase_characters   = true
  require_uppercase_characters   = true
  require_numbers                = true
  require_symbols                = true
  allow_users_to_change_password = var.password_policy.allow_users_to_change_password
  max_password_age               = var.password_policy.max_password_age
  password_reuse_prevention      = var.password_policy.password_reuse_prevention
}

resource "aws_iam_account_alias" "this" {
  count = var.account_alias != null ? 1 : 0

  account_alias = var.account_alias
}
