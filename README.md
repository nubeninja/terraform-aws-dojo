# AWS Dojo

> Audit-ready AWS landing zone in plain Terraform. Runs on AWS Organizations alone (Control Tower optional), secure by default with every control mapped to CIS, AWS FSBP and NIST 800-53, and built-in audit evidence for who changed what.

**AWS Dojo** (`terraform-aws-dojo`) is a Terraform module that builds a secure multi-account AWS landing zone on AWS Organizations alone. Control Tower is optional. Guardrails are on by default, you opt out, not in.

> **Status: v0.2 (in progress).** Organization, OUs, accounts and an SCP guardrail library (v0.1), plus the `logging`, `security`, `identity` and `account-baseline` submodules (v0.2). See the [roadmap](#roadmap).

## Why

| Gap in today's options | What AWS Dojo does |
| --- | --- |
| Most Terraform landing zones need Control Tower | Runs on AWS Organizations alone. Control Tower stays optional. |
| Guardrails are opt-in and unmapped | Secure by default. Every control is mapped to a framework reference ([docs](docs/compliance-mapping.md)). |
| Terraform shows what changed, not who approved it | Provides an immutable evidence store (S3 Object Lock, KMS CMK) fed by an organization CloudTrail. |

## Usage

```hcl
module "dojo" {
  source  = "nubeninja/dojo/aws"
  version = "~> 0.1"

  organizational_units = {
    security  = {}
    workloads = {}
    sandbox   = { parent = "workloads" }
  }

  guardrails = {
    allowed_regions       = ["eu-west-1", "eu-central-1", "us-east-1"]
    exempt_principal_arns = ["arn:aws:iam::*:role/aws-reserved/sso.amazonaws.com/*/AWSReservedSSO_Admin_*"]
  }

  # Nothing is attached until you set a target. Start with a sandbox OU.
  guardrail_targets = ["sandbox"]
}
```

Run it with credentials for the **management account**. See [`examples/minimal`](examples/minimal).

## Guardrails (all on by default)

| Group | Guardrail | Prevents |
| --- | --- | --- |
| core | `deny_leave_organization` | Accounts leaving the organization |
| core | `deny_root_user` | Any action by the root user of member accounts |
| core | `deny_disable_security_services` | Stopping or deleting CloudTrail, Config, GuardDuty, Security Hub, Access Analyzer |
| core | `deny_disable_s3_public_access_block` | Changing account-level S3 Block Public Access |
| hardening | `require_imdsv2` | Launching EC2 instances without IMDSv2 |
| hardening | `deny_iam_users` | Creating IAM users, access keys, console passwords (use SSO) |
| region | `allowed_regions` | Actions outside your allowed regions (off until you set a list) |

Statements are grouped into at most three SCPs, so a target stays under the AWS limit of five SCPs.

## Landing zone submodules (v0.2)

A landing zone spans several accounts, so each part is its own submodule that you call with the provider for the right account. The root module keeps v0.1's single-provider interface.

| Submodule | Providers | Builds |
| --- | --- | --- |
| [`modules/logging`](modules/logging) | `aws` = log archive, `aws.management` | S3 log archive with Object Lock (GOVERNANCE, 365 days by default), KMS CMK with rotation, TLS-only bucket policy, organization multi-region CloudTrail with log file validation, optional AWS Config delivery |
| [`modules/security`](modules/security) | `aws` = security (audit), `aws.management` | GuardDuty and Security Hub (FSBP and CIS v3.0) in every region in `regions`, Inspector and an organization Access Analyzer in the home region, optional AWS Config for the whole organization (`enable_config`). Delegated to the security account and auto-enabled for all members. |
| [`modules/identity`](modules/identity) | `aws` = management (or delegated admin), in the Identity Center region | IAM Identity Center permission sets, groups (or SCIM groups looked up by name) and account assignments |
| [`modules/account-baseline`](modules/account-baseline) | `aws` = the member account | Account S3 Block Public Access, EBS default encryption, EBS snapshot and AMI public sharing blocks, IMDSv2 account default, CIS password policy |

```hcl
module "logging" {
  source    = "nubeninja/dojo/aws//modules/logging"
  providers = { aws = aws.log_archive, aws.management = aws.management }
}

module "security" {
  source    = "nubeninja/dojo/aws//modules/security"
  providers = { aws = aws.security, aws.management = aws.management }
}
```

See [`examples/complete`](examples/complete) for all five pieces wired together, in two stages (create the accounts, then build the landing zone in them).

Every module requires AWS provider 6.39 or later (`aws_organizations_aws_service_access` and the per-resource `region` argument).

**Before you apply v0.2:**
- Trusted access. The root module enables it for every service the submodules use (`aws_service_access_principals`), whether it creates the organization or adopts an existing one. Set `aws_service_access_principals = []` to manage it yourself.
- Enable IAM Identity Center once in the console, and run `identity` in its region (`identity_center_region`).
- If the organization already has an organization trail, a second one from `logging` is billed as an additional copy of management events. See [`modules/logging`](modules/logging).

## Scope

**In the module:** organization, OUs, accounts, SCP guardrails, log archive and organization trail, security services, identity, account baseline.

**Deliberately out of the module:** Terraform state bootstrap, CI/CD and OIDC setup, networking, workloads. These are separate concerns with their own repos and docs.

## Limitations to know

- SCPs **never apply to the management account**. Keep it empty of workloads.
- `guardrail_targets` is empty by default. Nothing is attached until you name a target, and the plan warns when guardrails are enabled without one. Start with a sandbox OU before you add more OUs or `"root"`.
- The SCP policy type must be enabled on the root. With `create_organization = false` the module does not enable it for you. It does enable trusted access (`aws_service_access_principals`).
- A target can hold at most five SCPs (the default `FullAWSAccess` counts as one).
- `close_on_deletion` defaults to `false`: destroying an account resource removes it from state and the organization flow, it does not close the AWS account.
- Two OU levels are supported.
- The log archive bucket uses Object Lock. Objects cannot be removed before their retention ends (COMPLIANCE mode: by nobody, including root), and the bucket cannot be deleted while it holds locked objects. Start with GOVERNANCE.
- `security` covers GuardDuty, Security Hub and Config in every region in `regions`; Inspector and Access Analyzer stay in the home region. The regional parts of `account-baseline` apply to the provider's region only: call it once per region you use.

## Compliance mapping

Controls are **mapped to** framework references to help you build evidence. This is **not** a compliance certification, and using the module does not make an environment compliant. Verify mappings against the version of each standard you are assessed against. See [docs/compliance-mapping.md](docs/compliance-mapping.md).

## Roadmap

- **v0.1** organization, OUs, accounts, guardrails (done)
- **v0.2** (built, pending real-account testing) `logging` (org CloudTrail, S3 Object Lock, CMK), `security` (GuardDuty, Security Hub, Inspector, Access Analyzer), `identity` (IAM Identity Center), `account-baseline`
- **later** audit-evidence guide for pipelines, optional Control Tower integration

## Documentation

Inputs, outputs, providers and resources for the root module, every submodule and every example are generated by [terraform-docs](https://terraform-docs.io) from the Terraform code, using the shared [`.terraform-docs.yml`](.terraform-docs.yml). Each `README.md` has one generated block, delimited by `BEGIN_TF_DOCS` and `END_TF_DOCS` HTML comments; edit the `description` of a variable or output in the `.tf` files, not the README. Everything outside the markers is hand-written. CI fails when the generated docs are out of date.

```bash
# Regenerate every README (pre-commit does this for you)
for d in $(find . -name main.tf -not -path '*/.terraform/*' -exec dirname {} \;); do
  terraform-docs --config .terraform-docs.yml "$d"
done
```

Architecture and flow diagrams (Draw.io with official AWS shapes, plus Mermaid) are in [`docs/diagrams`](docs/diagrams). They show what the code builds and are refreshed by the `diagram-architect` Claude Code subagent.

## Develop locally

```bash
terraform fmt -recursive
terraform init -backend=false && terraform validate -no-tests
terraform test            # needs Terraform >= 1.7 (mock providers)
pre-commit run --all-files   # fmt, validate, tflint, terraform-docs
```

Try it against a test organization with [`examples/minimal`](examples/minimal). Expect SCP changes to affect member accounts in the target OU.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.5.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 6.39 |



## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_guardrails"></a> [guardrails](#module\_guardrails) | ./modules/guardrails | n/a |
| <a name="module_organization"></a> [organization](#module\_organization) | ./modules/organization | n/a |



## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_accounts"></a> [accounts](#input\_accounts) | Member accounts to create, keyed by a stable identifier. ou is the key of an entry in organizational\_units; null places the account under the root. | ```map(object({ name = string email = string ou = optional(string) role_name = optional(string, "OrganizationAccountAccessRole") iam_user_access_to_billing = optional(string, "DENY") close_on_deletion = optional(bool, false) tags = optional(map(string), {}) }))``` | `{}` | no |
| <a name="input_aws_service_access_principals"></a> [aws\_service\_access\_principals](#input\_aws\_service\_access\_principals) | AWS service principals to enable trusted access for. Applied both when the module creates the organization and when it adopts an existing one. The default covers every service the landing zone submodules use (CloudTrail, Config, CloudFormation StackSets, GuardDuty, Security Hub, Inspector, Access Analyzer, IAM Identity Center). Set [] to manage trusted access outside this module. | `list(string)` | ```[ "access-analyzer.amazonaws.com", "cloudtrail.amazonaws.com", "config.amazonaws.com", "guardduty.amazonaws.com", "inspector2.amazonaws.com", "member.org.stacksets.cloudformation.amazonaws.com", "securityhub.amazonaws.com", "sso.amazonaws.com" ]``` | no |
| <a name="input_create_organization"></a> [create\_organization](#input\_create\_organization) | Create the AWS Organization. Leave false to adopt an existing organization (the default). When false, the SCP policy type must already be enabled on the organization root. | `bool` | `false` | no |
| <a name="input_enabled_policy_types"></a> [enabled\_policy\_types](#input\_enabled\_policy\_types) | Organization policy types to enable on the root. Only used when create\_organization is true. | `list(string)` | ```[ "SERVICE_CONTROL_POLICY" ]``` | no |
| <a name="input_feature_set"></a> [feature\_set](#input\_feature\_set) | Organization feature set. Only used when create\_organization is true. SCPs require ALL. | `string` | `"ALL"` | no |
| <a name="input_guardrail_targets"></a> [guardrail\_targets](#input\_guardrail\_targets) | Where to attach the guardrails: keys of organizational\_units, and/or "root" for the organization root. Empty by default, so nothing is attached until you choose a target. Start with a sandbox OU, not the root. With guardrails enabled and no target, no SCPs are created and the plan shows a warning. | `list(string)` | `[]` | no |
| <a name="input_guardrails"></a> [guardrails](#input\_guardrails) | SCP guardrail settings. Every guardrail is on by default; set a flag to false to opt out. allowed\_regions = [] disables the region restriction. | ```object({ enabled = optional(bool, true) name_prefix = optional(string, "dojo") deny_leave_organization = optional(bool, true) deny_root_user = optional(bool, true) deny_disable_security_services = optional(bool, true) deny_disable_s3_public_access_block = optional(bool, true) require_imdsv2 = optional(bool, true) deny_iam_users = optional(bool, true) allowed_regions = optional(list(string), []) region_restriction_exempt_actions = optional(list(string)) exempt_principal_arns = optional(list(string), []) })``` | `{}` | no |
| <a name="input_organizational_units"></a> [organizational\_units](#input\_organizational\_units) | Organizational units keyed by name. Set parent to the key of a top-level OU for a child OU (two levels supported). The key "root" is reserved. | ```map(object({ parent = optional(string) tags = optional(map(string), {}) }))``` | `{}` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to every taggable resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_account_ids"></a> [account\_ids](#output\_account\_ids) | Map of account key to account ID. |
| <a name="output_enabled_guardrails"></a> [enabled\_guardrails](#output\_enabled\_guardrails) | Names of the guardrails that are enabled. |
| <a name="output_guardrail_policy_ids"></a> [guardrail\_policy\_ids](#output\_guardrail\_policy\_ids) | Map of SCP group (core, hardening, region) to SCP ID. |
| <a name="output_management_account_id"></a> [management\_account\_id](#output\_management\_account\_id) | ID of the management account. |
| <a name="output_organization_arn"></a> [organization\_arn](#output\_organization\_arn) | ARN of the AWS Organization. |
| <a name="output_organization_id"></a> [organization\_id](#output\_organization\_id) | ID of the AWS Organization. |
| <a name="output_organizational_unit_ids"></a> [organizational\_unit\_ids](#output\_organizational\_unit\_ids) | Map of OU key to OU ID. |
| <a name="output_root_id"></a> [root\_id](#output\_root\_id) | ID of the organization root. |
| <a name="output_service_access_principals"></a> [service\_access\_principals](#output\_service\_access\_principals) | Service principals the module enables trusted access for in the organization. |
<!-- END_TF_DOCS -->

## License

Apache-2.0
