# Changelog

## Unreleased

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
