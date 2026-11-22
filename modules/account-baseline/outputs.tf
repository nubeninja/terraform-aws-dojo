output "enabled_controls" {
  description = "Names of the baseline controls this module manages."
  value = compact([
    var.s3_block_public_access ? "s3_block_public_access" : "",
    var.ebs_encryption_by_default ? "ebs_encryption_by_default" : "",
    var.block_public_ebs_snapshots ? "block_public_ebs_snapshots" : "",
    var.block_public_amis ? "block_public_amis" : "",
    var.require_imdsv2_by_default ? "require_imdsv2_by_default" : "",
    var.password_policy.enabled ? "password_policy" : "",
  ])
}
