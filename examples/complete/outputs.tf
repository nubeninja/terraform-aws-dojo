output "account_ids" {
  description = "Map of account key to account ID. Use these for log_archive_account_id and security_account_id in stage 2."
  value       = module.dojo.account_ids
}

output "service_access_principals" {
  description = "Service principals with trusted access enabled by the module."
  value       = module.dojo.service_access_principals
}

output "log_archive_bucket" {
  description = "Name of the log archive bucket (stage 2)."
  value       = try(module.logging[0].bucket_name, null)
}

output "trail_arn" {
  description = "ARN of the organization trail (stage 2)."
  value       = try(module.logging[0].trail_arn, null)
}

output "security_services" {
  description = "Security services managed in the security account (stage 2)."
  value       = try(module.security[0].enabled_services, [])
}

output "permission_set_arns" {
  description = "Map of permission set name to ARN (stage 2)."
  value       = try(module.identity[0].permission_set_arns, {})
}
