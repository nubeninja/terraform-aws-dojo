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
  description = "ARNs of the Security Hub standards the security account is subscribed to, across all regions. Under central enrolment, the standards in the configuration policy (home region ARNs)."
  value       = var.enable_central_enrollment && var.enable_securityhub ? sort(local.securityhub_policy_standard_arns) : sort([for s in aws_securityhub_standards_subscription.this : s.standards_arn])
}

output "securityhub_configuration_policy_id" {
  description = "ID of the Security Hub central configuration policy, or null when enable_central_enrollment is false."
  value       = try(aws_securityhub_configuration_policy.this[0].id, null)
}

output "inspector_member_account_ids" {
  description = "Member accounts associated with the Inspector delegated administrator by central enrolment."
  value       = sort(tolist(local.inspector_member_account_ids))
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

output "central_enrollment" {
  description = "Whether every existing account is enrolled (enable_central_enrollment)."
  value       = var.enable_central_enrollment
}
