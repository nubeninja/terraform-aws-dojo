output "organization_id" {
  description = "ID of the AWS Organization."
  value       = local.organization_id
}

output "organization_arn" {
  description = "ARN of the AWS Organization."
  value       = local.organization_arn
}

output "root_id" {
  description = "ID of the organization root."
  value       = local.root_id
}

output "management_account_id" {
  description = "ID of the management account."
  value       = local.management_account_id
}

output "organizational_unit_ids" {
  description = "Map of OU key to OU ID."
  value       = local.ou_ids
}

output "account_ids" {
  description = "Map of account key to account ID."
  value       = { for k, a in aws_organizations_account.this : k => a.id }
}

output "account_arns" {
  description = "Map of account key to account ARN."
  value       = { for k, a in aws_organizations_account.this : k => a.arn }
}

output "service_access_principals" {
  description = "Service principals this module enables trusted access for."
  value       = sort(var.aws_service_access_principals)
}
