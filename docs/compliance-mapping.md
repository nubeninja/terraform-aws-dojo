# Compliance mapping (draft)

This is a **draft** mapping. The module's guardrails support these controls, they do not satisfy them on their own, and several controls are detective (they need the service enabled, which arrives in v0.2).
Verify every reference against the version of the standard you are assessed against before relying on it.

| Guardrail | What it protects | AWS FSBP / Security Hub reference | Other references | Status |
| --- | --- | --- | --- | --- |
| `deny_root_user` | Root user activity in member accounts | IAM.4 (root access key must not exist) | CIS AWS Foundations: root user usage (control number differs by benchmark version) | draft, verify |
| `deny_iam_users` | Long-lived IAM credentials | IAM.2 (users should not have policies attached) | NIST 800-53: AC-2, IA-2 (to confirm) | draft, verify |
| `require_imdsv2` | EC2 metadata credential theft | EC2.8 (EC2 instances should use IMDSv2) | | draft, verify |
| `deny_disable_s3_public_access_block` | Public S3 exposure | S3.1 (S3 block public access) | | draft, verify |
| `deny_disable_security_services` | Loss of detective controls | CloudTrail.1, Config.1, GuardDuty.1 (services stay enabled) | NIST 800-53: AU-2, AU-9 (to confirm) | draft, verify |
| `deny_leave_organization` | Escaping organization guardrails | n/a | Organizational policy | draft |
| `allowed_regions` | Data residency | n/a | Your residency policy; GDPR / DORA considerations | draft |

Open items:
- Confirm every ID against the current Security Hub standards.
- Add CIS benchmark control numbers per version.
- Add a DORA / NIS2 note, written as a mapping of evidence, not a compliance claim.
