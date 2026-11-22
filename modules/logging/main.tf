# Central log archive and organization CloudTrail.
#
# Providers:
#   aws            - the log archive account (bucket and CMK live here)
#   aws.management - the organization management account (the trail lives here)
#
# Prerequisite: trusted access for cloudtrail.amazonaws.com is enabled in the
# organization (aws_service_access_principals on the root module).
#
# Cost note: if the organization already has an organization trail, a second
# one (create_trail = true) delivers a second copy of management events, which
# CloudTrail charges for. Set create_trail = false, or remove the old trail
# once this one delivers.

data "aws_caller_identity" "log_archive" {}
data "aws_partition" "current" {}
data "aws_region" "current" {}

data "aws_caller_identity" "management" {
  provider = aws.management
}

data "aws_organizations_organization" "this" {
  provider = aws.management
}

locals {
  partition      = data.aws_partition.current.partition
  region         = data.aws_region.current.region
  log_account_id = data.aws_caller_identity.log_archive.account_id
  mgmt_id        = data.aws_caller_identity.management.account_id
  org_id         = data.aws_organizations_organization.this.id

  bucket_name = coalesce(var.bucket_name, "${var.name_prefix}-cloudtrail-${local.log_account_id}-${local.region}")
  bucket_arn  = "arn:${local.partition}:s3:::${local.bucket_name}"
  trail_arn   = "arn:${local.partition}:cloudtrail:${local.region}:${local.mgmt_id}:trail/${var.trail_name}"
}

# ---------------------------------------------------------------------------
# KMS customer managed key
# ---------------------------------------------------------------------------

data "aws_iam_policy_document" "kms" {
  # A KMS key policy's Resource "*" means "this key" only, and kms:* for the
  # owning account root is the AWS default key policy that delegates to IAM.
  # checkov:skip=CKV_AWS_109:Key policy: "*" is scoped to this key; the account root statement is the AWS default.
  # checkov:skip=CKV_AWS_111:Key policy: "*" is scoped to this key; CloudTrail use is constrained by aws:SourceArn and encryption context.
  # checkov:skip=CKV_AWS_356:Key policy: Resource "*" always refers to the key the policy is attached to.
  statement {
    sid       = "EnableLogArchiveAccountAdministration"
    actions   = ["kms:*"]
    resources = ["*"]

    principals {
      type        = "AWS"
      identifiers = ["arn:${local.partition}:iam::${local.log_account_id}:root"]
    }
  }

  statement {
    sid       = "AllowCloudTrailEncrypt"
    actions   = ["kms:GenerateDataKey*"]
    resources = ["*"]

    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "kms:EncryptionContext:aws:cloudtrail:arn"
      values   = ["arn:${local.partition}:cloudtrail:*:${local.mgmt_id}:trail/*"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceArn"
      values   = [local.trail_arn]
    }
  }

  statement {
    sid       = "AllowCloudTrailDescribeKey"
    actions   = ["kms:DescribeKey"]
    resources = ["*"]

    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }
  }

  dynamic "statement" {
    for_each = var.enable_config_delivery ? [1] : []

    content {
      sid       = "AllowConfigDelivery"
      actions   = ["kms:Decrypt", "kms:GenerateDataKey"]
      resources = ["*"]

      principals {
        type        = "Service"
        identifiers = ["config.amazonaws.com"]
      }

      condition {
        test     = "StringEquals"
        variable = "aws:SourceOrgID"
        values   = [local.org_id]
      }
    }
  }

  dynamic "statement" {
    for_each = length(var.log_reader_principal_arns) > 0 ? [1] : []

    content {
      sid       = "AllowLogReadersDecrypt"
      actions   = ["kms:Decrypt", "kms:DescribeKey"]
      resources = ["*"]

      principals {
        type        = "AWS"
        identifiers = var.log_reader_principal_arns
      }

      condition {
        test     = "StringLike"
        variable = "kms:EncryptionContext:aws:cloudtrail:arn"
        values   = ["arn:${local.partition}:cloudtrail:*:${local.mgmt_id}:trail/*"]
      }
    }
  }
}

resource "aws_kms_key" "this" {
  description             = "Encrypts the organization CloudTrail logs (${var.name_prefix})."
  enable_key_rotation     = true
  deletion_window_in_days = var.kms_key_deletion_window_days
  policy                  = data.aws_iam_policy_document.kms.json
  tags                    = var.tags
}

resource "aws_kms_alias" "this" {
  name          = "alias/${var.name_prefix}-cloudtrail"
  target_key_id = aws_kms_key.this.key_id
}

# ---------------------------------------------------------------------------
# Log archive bucket (immutable with S3 Object Lock)
# ---------------------------------------------------------------------------

resource "aws_s3_bucket" "this" {
  # checkov:skip=CKV_AWS_144:Cross-region replication of an Object Lock archive is a cost and residency decision; planned as an opt-in.
  # checkov:skip=CKV2_AWS_62:Event notifications are not needed for an append-only log archive.
  bucket              = local.bucket_name
  object_lock_enabled = true
  tags                = var.tags

  lifecycle {
    precondition {
      condition     = var.expiration_days == null || try(var.expiration_days > var.object_lock_retention_days, false)
      error_message = "expiration_days must be longer than object_lock_retention_days."
    }
  }
}

resource "aws_s3_bucket_ownership_controls" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_public_access_block" "this" {
  bucket = aws_s3_bucket.this.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "this" {
  bucket = aws_s3_bucket.this.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_object_lock_configuration" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    default_retention {
      mode = var.object_lock_mode
      days = var.object_lock_retention_days
    }
  }

  depends_on = [aws_s3_bucket_versioning.this]
}

resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    bucket_key_enabled = true

    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.this.arn
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "this" {
  count  = var.transition_to_glacier_days != null || var.expiration_days != null ? 1 : 0
  bucket = aws_s3_bucket.this.id

  rule {
    id     = "log-retention"
    status = "Enabled"

    filter {}

    dynamic "transition" {
      for_each = var.transition_to_glacier_days != null ? [var.transition_to_glacier_days] : []

      content {
        days          = transition.value
        storage_class = "GLACIER"
      }
    }

    dynamic "expiration" {
      for_each = var.expiration_days != null ? [var.expiration_days] : []

      content {
        days = expiration.value
      }
    }

    dynamic "noncurrent_version_expiration" {
      for_each = var.expiration_days != null ? [var.expiration_days] : []

      content {
        noncurrent_days = noncurrent_version_expiration.value
      }
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }

  depends_on = [aws_s3_bucket_versioning.this]
}

resource "aws_s3_bucket_logging" "this" {
  count = var.access_log_bucket != null ? 1 : 0

  bucket        = aws_s3_bucket.this.id
  target_bucket = var.access_log_bucket
  target_prefix = "s3-access/${local.bucket_name}/"
}

data "aws_iam_policy_document" "bucket" {
  statement {
    sid       = "DenyInsecureTransport"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = [local.bucket_arn, "${local.bucket_arn}/*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }

  statement {
    sid       = "AWSCloudTrailAclCheck"
    actions   = ["s3:GetBucketAcl"]
    resources = [local.bucket_arn]

    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceArn"
      values   = [local.trail_arn]
    }
  }

  statement {
    sid     = "AWSCloudTrailWrite"
    actions = ["s3:PutObject"]
    resources = [
      "${local.bucket_arn}/AWSLogs/${local.mgmt_id}/*",
      "${local.bucket_arn}/AWSLogs/${local.org_id}/*",
    ]

    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "s3:x-amz-acl"
      values   = ["bucket-owner-full-control"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceArn"
      values   = [local.trail_arn]
    }
  }

  # AWS Config delivery from every account in the organization. Config writes
  # as the config.amazonaws.com service principal when the bucket is in
  # another account.
  dynamic "statement" {
    for_each = var.enable_config_delivery ? [1] : []

    content {
      sid       = "AWSConfigBucketCheck"
      actions   = ["s3:GetBucketAcl", "s3:ListBucket"]
      resources = [local.bucket_arn]

      principals {
        type        = "Service"
        identifiers = ["config.amazonaws.com"]
      }

      condition {
        test     = "StringEquals"
        variable = "aws:SourceOrgID"
        values   = [local.org_id]
      }
    }
  }

  dynamic "statement" {
    for_each = var.enable_config_delivery ? [1] : []

    content {
      sid       = "AWSConfigBucketDelivery"
      actions   = ["s3:PutObject"]
      resources = ["${local.bucket_arn}/AWSLogs/*/Config/*"]

      principals {
        type        = "Service"
        identifiers = ["config.amazonaws.com"]
      }

      condition {
        test     = "StringEquals"
        variable = "s3:x-amz-acl"
        values   = ["bucket-owner-full-control"]
      }

      condition {
        test     = "StringEquals"
        variable = "aws:SourceOrgID"
        values   = [local.org_id]
      }
    }
  }

  dynamic "statement" {
    for_each = length(var.log_reader_principal_arns) > 0 ? [1] : []

    content {
      sid       = "AllowLogReaders"
      actions   = ["s3:GetObject", "s3:ListBucket"]
      resources = [local.bucket_arn, "${local.bucket_arn}/*"]

      principals {
        type        = "AWS"
        identifiers = var.log_reader_principal_arns
      }
    }
  }
}

resource "aws_s3_bucket_policy" "this" {
  bucket = aws_s3_bucket.this.id
  policy = data.aws_iam_policy_document.bucket.json

  depends_on = [aws_s3_bucket_public_access_block.this]
}

# ---------------------------------------------------------------------------
# Organization trail (management account)
# ---------------------------------------------------------------------------

resource "aws_cloudtrail" "this" {
  # checkov:skip=CKV_AWS_252:SNS delivery notifications are optional and planned as an opt-in.
  # checkov:skip=CKV2_AWS_10:CloudWatch Logs delivery for an organization trail is a cost decision; planned as an opt-in.
  count    = var.create_trail ? 1 : 0
  provider = aws.management

  name                          = var.trail_name
  s3_bucket_name                = aws_s3_bucket.this.id
  kms_key_id                    = aws_kms_key.this.arn
  is_organization_trail         = true
  is_multi_region_trail         = true
  include_global_service_events = true
  enable_log_file_validation    = true
  tags                          = var.tags

  depends_on = [
    aws_s3_bucket_policy.this,
    aws_s3_bucket_server_side_encryption_configuration.this,
  ]
}
