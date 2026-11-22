output "policy_ids" {
  description = "Map of policy group (core, hardening, region) to SCP ID."
  value       = { for k, p in aws_organizations_policy.this : k => p.id }
}

output "policy_arns" {
  description = "Map of policy group to SCP ARN."
  value       = { for k, p in aws_organizations_policy.this : k => p.arn }
}

output "enabled_guardrails" {
  description = "Names of the guardrails that are enabled."
  value       = sort(keys(local.enabled_statements))
}

output "attached_to" {
  description = "Map of target label to the target ID the SCPs are attached to."
  value       = var.targets
}
