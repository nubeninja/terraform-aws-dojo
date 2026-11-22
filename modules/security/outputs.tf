output "security_account_id" {
  description = "ID of the delegated administrator (security) account."
  value       = local.security_account_id
}

output "guardduty_detector_id" {
  description = "GuardDuty detector ID in the security account, or null when disabled."
  value       = try(aws_guardduty_detector.security[0].id, null)
}

output "securityhub_standards_arns" {
  description = "ARNs of the Security Hub standards the security account is subscribed to."
  value       = [for s in aws_securityhub_standards_subscription.this : s.standards_arn]
}

output "access_analyzer_arn" {
  description = "ARN of the organization analyzer, or null when disabled."
  value       = try(aws_accessanalyzer_analyzer.organization[0].arn, null)
}

output "enabled_services" {
  description = "Names of the security services this module manages."
  value = compact([
    var.enable_guardduty ? "guardduty" : "",
    var.enable_securityhub ? "securityhub" : "",
    var.enable_inspector ? "inspector" : "",
    var.enable_access_analyzer ? "access-analyzer" : "",
  ])
}
