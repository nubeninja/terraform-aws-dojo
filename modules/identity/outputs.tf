output "instance_arn" {
  description = "ARN of the IAM Identity Center instance."
  value       = local.instance_arn
}

output "identity_store_id" {
  description = "ID of the Identity Store."
  value       = local.identity_store_id
}

output "permission_set_arns" {
  description = "Map of permission set name to ARN."
  value       = { for k, p in aws_ssoadmin_permission_set.this : k => p.arn }
}

output "group_ids" {
  description = "Map of group display name to group ID, for groups created or looked up by this module."
  value       = local.group_ids
}
