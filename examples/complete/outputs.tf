output "log_archive_bucket" {
  value = module.logging.bucket_name
}

output "trail_arn" {
  value = module.logging.trail_arn
}

output "security_services" {
  value = module.security.enabled_services
}

output "permission_set_arns" {
  value = module.identity.permission_set_arns
}
