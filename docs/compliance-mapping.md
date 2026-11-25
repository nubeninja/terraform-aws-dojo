# Compliance mapping (draft)

This is a **draft** mapping. The module's guardrails support these controls, they do not satisfy them on their own, and several controls are detective (they need the service enabled, which the v0.2 `security` and `logging` submodules do).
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
| `logging`: organization trail | Audit trail for every account and region | CloudTrail.1 (multi-region trail), CloudTrail.4 (log file validation), CloudTrail.2 (encryption at rest) | NIST 800-53: AU-2, AU-9, AU-11 (to confirm) | draft, verify |
| `logging`: log archive bucket | Tamper-resistant evidence | S3.5 (SSL only), S3.8 (block public access, bucket), S3.15 (Object Lock) | NIST 800-53: AU-9 (to confirm) | draft, verify |
| `logging`: CMK rotation | Key hygiene | KMS.4 (key rotation) | | draft, verify |
| `security`: GuardDuty | Threat detection | GuardDuty.1 | NIST 800-53: SI-4 (to confirm) | draft, verify |
| `security`: Security Hub | Posture management | n/a (enables the standards) | | draft |
| `security`: AWS Config (`enable_config`) | Resource configuration history, input for Security Hub controls | Config.1 (AWS Config should be enabled) | NIST 800-53: CM-8 (to confirm) | draft, verify |
| `security`: multi-region GuardDuty and Security Hub (`regions`) | Detection in every used region | GuardDuty.1 | | draft, verify |
| `security`: central enrolment (`enable_central_enrollment`) | Detective controls in every existing account, not only new ones | GuardDuty.1, SecurityHub.1 (Security Hub should be enabled) | NIST 800-53: SI-4, CA-7 (to confirm) | draft, verify |
| `security`: Access Analyzer | External access findings | IAM.28 (external access analyzer enabled) | | draft, verify |
| `security`: Inspector | Vulnerability scanning | Inspector.1 to Inspector.4 | NIST 800-53: RA-5 (to confirm) | draft, verify |
| `identity` | Centralised, short-lived access | n/a | NIST 800-53: AC-2, IA-2 (to confirm) | draft |
| `account-baseline`: S3 BPA | Public S3 exposure | S3.1 | | draft, verify |
| `account-baseline`: EBS default encryption | Data at rest | EC2.7 | | draft, verify |
| `account-baseline`: snapshot block | Public snapshots | EC2.1 | | draft, verify |
| `account-baseline`: password policy | Weak IAM passwords | IAM.7 | CIS AWS Foundations: password policy | draft, verify |

Open items:
- Confirm every ID against the current Security Hub standards.
- Add CIS benchmark control numbers per version.
- Add a DORA / NIS2 note, written as a mapping of evidence, not a compliance claim.
