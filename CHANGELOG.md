# Changelog

## Unreleased

### Phase 1 (safe defaults, enrolment, Access Analyzer)
- **Breaking:** root `guardrail_targets` defaults to `[]` instead of `["root"]`. With no target, no SCPs are created and a `check` warns in the plan. Set `guardrail_targets = ["sandbox"]` (or another OU key) to attach.
- `security`: `enable_central_enrollment` (off by default) enrols every existing account: GuardDuty `ALL`, Security Hub central configuration (a configuration policy associated with the organization root) and Inspector member associations. **Breaking:** with it off, GuardDuty now auto-enables `NEW` accounts only (was `ALL`), so enrolling existing accounts is an explicit, paid choice.
- `security`: the Access Analyzer service-linked role is now an `aws_iam_service_linked_role` on the `aws.management` provider, replacing the unreleased `local-exec` AWS CLI call. No AWS CLI or bash needed (HCP Terraform, Windows). New `create_access_analyzer_service_linked_role` (default `true`); set it `false` or import the role when it already exists.

### Fixes from the first real-organization test
- **Breaking:** `identity` `account_assignments` is now a map keyed by a static label. Account IDs computed in the same run (for example `module.dojo.account_ids`) no longer fail with "Invalid for_each argument".
- **Breaking:** every module requires AWS provider `>= 6.39`. The root module said `>= 5.0` while `logging` and `security` needed 6.x.
- Root and `organization`: `aws_service_access_principals` now also applies to an adopted organization (one `aws_organizations_aws_service_access` per principal) and defaults to every service the landing zone uses.
- `security`: `regions` runs GuardDuty and Security Hub in several regions, with a Security Hub finding aggregator in the home region. Resource addresses change from `[0]` to `["<region>"]`.
- `security`: `enable_config` (off by default) adds AWS Config to member accounts through a service-managed StackSet, to the management account, and an organization aggregator in the security account. `logging`: `enable_config_delivery` lets Config write to the log archive.
- `identity`: `identity_center_region`, and a clear error when no Identity Center instance exists in the region.
- Docs: two-stage flow in `examples/complete`, cost of a duplicate organization trail, Identity Center region.

### v0.2
- `logging` submodule: S3 log archive with Object Lock, KMS CMK with rotation, TLS-only bucket policy, organization multi-region CloudTrail with log file validation.
- `security` submodule: GuardDuty, Security Hub (FSBP, CIS v3.0), Inspector and an organization Access Analyzer delegated to a security account.
- `identity` submodule: IAM Identity Center permission sets, groups and account assignments.
- `account-baseline` submodule: S3 Block Public Access, EBS default encryption, snapshot and AMI public sharing blocks, IMDSv2 default, password policy.
- `examples/complete` wiring every piece together; tests for every submodule.

### v0.1
- Initial scaffold: root module, `organization` and `guardrails` submodules, minimal example.
- Fix: OU parent validation failed with an index error instead of the validation message for unknown parents.
- Fix: guardrail tests failed under `mock_provider` (mocked policy JSON).
