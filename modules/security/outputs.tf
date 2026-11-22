output "security_account_id" {
  description = "ID of the delegated administrator (security) account."
  value       = local.security_account_id
}

output "regions" {
  description = "Regions where GuardDuty, Security Hub and AWS Config are managed."
  value       = sort(tolist(local.regions))
}

output "guardduty_detector_id" {
  description = "GuardDuty detector ID in the security account's home region, or null when disabled."
  value       = try(aws_guardduty_detector.security[local.home_region].id, null)
}

output "guardduty_detector_ids" {
  description = "Map of region to GuardDuty detector ID in the security account."
  value       = { for r, d in aws_guardduty_detector.security : r => d.id }
}

output "securityhub_standards_arns" {
  description = "ARNs of the Security Hub standards the security account is subscribed to, across all regions."
  value       = sort([for s in aws_securityhub_standards_subscription.this : s.standards_arn])
}

output "access_analyzer_arn" {
  description = "ARN of the organization analyzer, or null when disabled."
  value       = try(aws_accessanalyzer_analyzer.organization[0].arn, null)
}

output "config_aggregator_arn" {
  description = "ARN of the organization AWS Config aggregator, or null when enable_config is false."
  value       = try(aws_config_configuration_aggregator.organization[0].arn, null)
}

output "enabled_services" {
  description = "Names of the security services this module manages."
  value = compact([
    var.enable_guardduty ? "guardduty" : "",
    var.enable_securityhub ? "securityhub" : "",
    var.enable_inspector ? "inspector" : "",
    var.enable_access_analyzer ? "access-analyzer" : "",
    var.enable_config ? "config" : "",
  ])
}
