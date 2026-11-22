output "organization_id" {
  description = "ID of the AWS Organization."
  value       = module.organization.organization_id
}

output "organization_arn" {
  description = "ARN of the AWS Organization."
  value       = module.organization.organization_arn
}

output "root_id" {
  description = "ID of the organization root."
  value       = module.organization.root_id
}

output "management_account_id" {
  description = "ID of the management account."
  value       = module.organization.management_account_id
}

output "organizational_unit_ids" {
  description = "Map of OU key to OU ID."
  value       = module.organization.organizational_unit_ids
}

output "account_ids" {
  description = "Map of account key to account ID."
  value       = module.organization.account_ids
}

output "service_access_principals" {
  description = "Service principals the module enables trusted access for in the organization."
  value       = module.organization.service_access_principals
}

output "guardrail_policy_ids" {
  description = "Map of SCP group (core, hardening, region) to SCP ID."
  value       = try(module.guardrails[0].policy_ids, {})
}

output "enabled_guardrails" {
  description = "Names of the guardrails that are enabled."
  value       = try(module.guardrails[0].enabled_guardrails, [])
}
