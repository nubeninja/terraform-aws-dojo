# AWS Dojo (terraform-aws-dojo)

Public Terraform module that builds a secure AWS landing zone on AWS Organizations alone (Control Tower optional). Published to the Terraform Registry as `nubeninja/dojo/aws`. Owner: Parth Mewada (nubeninja).

Three promises the module must keep:
1. Runs on AWS Organizations alone. Control Tower is optional.
2. Secure by default. Every control is mapped to a framework reference.
3. Produces audit evidence (who changed what, who approved which apply).

## Scope
- IN: organization, OUs, accounts, SCP guardrails. v0.2: logging (org CloudTrail, S3 Object Lock, CMK), security services (GuardDuty, Security Hub, Inspector, Access Analyzer), identity (IAM Identity Center), account baseline, audit-evidence store.
- OUT (never add to this module): state backend bootstrap, CI/CD and OIDC setup, networking (TGW, IPAM), workloads. Point to docs or a separate repo instead.

## Layout
- `main.tf variables.tf outputs.tf versions.tf` root module, wires the submodules
- `modules/organization` org, OUs (two levels), accounts
- `modules/guardrails` SCP library, grouped into 3 policies (core, hardening, region)
- `examples/minimal` runnable example, attaches to a sandbox OU only
- `tests/` `terraform test` files (mock providers, Terraform >= 1.7)
- `docs/compliance-mapping.md` draft mapping, every ID marked "verify"

## Module design rules
- No `provider` blocks inside the module. Use `required_providers`, and `configuration_aliases` for multi-account modules. The caller passes providers.
- Dynamic by input: `map(object)` variables with `for_each`. No hardcoded regions, account IDs, names or emails.
- Secure by default, opt out not in. Booleans default to the safe value. Features that cost money get an `enable_*` toggle.
- Use `optional()` with defaults. Use `nullable = false` where a null must fall back to the default.
- `for_each` keys must be known at plan time. Pass static labels as keys, computed IDs as values.
- Cross-variable checks go in resource `lifecycle.precondition`, not variable `validation` (needs Terraform 1.9).
- Support Terraform >= 1.5 and OpenTofu. Provider `hashicorp/aws >= 6.39` (needed for `aws_organizations_aws_service_access` and the per-resource `region` argument).
- Keep each SCP under 5120 characters and each target under 5 SCPs (FullAWSAccess counts).
- SCPs never apply to the management account. Keep that in the docs.
- Every new guardrail needs: a toggle, a test, a row in `docs/compliance-mapping.md`.

## Commands
```bash
terraform fmt -recursive
for d in . modules/organization modules/guardrails examples/minimal; do (cd $d && terraform init -backend=false && terraform validate); done
tflint --init && tflint --recursive
checkov -d . --framework terraform --quiet
terraform test
pre-commit run --all-files
```

## Rules for Claude in this repo
- Never run `terraform apply`, `terraform destroy`, or any delete or destroy action without Parth's explicit confirmation. `plan` is fine.
- Never commit or push unless asked. Commits must be GPG signed. Never skip signing or hooks.
- Never commit state, `tfplan`, `.tfvars`, credentials, account IDs of real accounts, or real emails.
- Never attach guardrails to the org root in examples or docs defaults. Examples use a sandbox OU.
- Claims: say "mapped to", never "compliant with" or "certified". Do not invent control IDs. Unverified IDs stay marked "verify".
- Do not widen scope (see Scope). If asked for an OUT item, say so and suggest a separate repo.
- Prefer small, reviewable changes. Run fmt and validate after edits. State plainly what was and was not run.
- Writing style: short, concrete, no marketing language, no em dashes in docs or posts.

## Release
Semver tags `vX.Y.Z` on `main`, signed (`git tag -s`). Update `CHANGELOG.md` first. The registry reads the tags. Publish at registry.terraform.io (Publish, Module) from the GitHub repo `nubeninja/terraform-aws-dojo`. The repo must stay public, and the repo description is the registry summary.

## Open items
- Add `LICENSE` (Apache-2.0).
- Verify every ID in `docs/compliance-mapping.md` against current standards.
- Run first `terraform validate` and `terraform test`. Scaffold was written without Terraform available.
- v0.2 modules (logging, security, identity, account-baseline) and the audit-evidence guide.
- LinkedIn post "Cloud Landing zone" (Tue 15 Dec) depends on a working v0.1 or v0.2.
