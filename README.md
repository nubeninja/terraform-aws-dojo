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

  # Start with a test OU. Move to "root" once you trust the result.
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
| [`modules/logging`](modules/logging) | `aws` = log archive, `aws.management` | S3 log archive with Object Lock (GOVERNANCE, 365 days by default), KMS CMK with rotation, TLS-only bucket policy, organization multi-region CloudTrail with log file validation |
| [`modules/security`](modules/security) | `aws` = security (audit), `aws.management` | GuardDuty, Security Hub (FSBP and CIS v3.0), Inspector and an organization Access Analyzer, delegated to the security account and auto-enabled for all members. Regional: call per region. |
| [`modules/identity`](modules/identity) | `aws` = management (or delegated admin) | IAM Identity Center permission sets, groups (or SCIM groups looked up by name) and account assignments |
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

See [`examples/complete`](examples/complete) for all five pieces wired together.

**Before you apply v0.2**, enable trusted access in the organization for `cloudtrail.amazonaws.com`, `guardduty.amazonaws.com`, `securityhub.amazonaws.com`, `inspector2.amazonaws.com`, `access-analyzer.amazonaws.com` and `sso.amazonaws.com` (`aws_service_access_principals` when the module creates the organization), and enable IAM Identity Center once in the console.

## Scope

**In the module:** organization, OUs, accounts, SCP guardrails, log archive and organization trail, security services, identity, account baseline.

**Deliberately out of the module:** Terraform state bootstrap, CI/CD and OIDC setup, networking, workloads. These are separate concerns with their own repos and docs.

## Limitations to know

- SCPs **never apply to the management account**. Keep it empty of workloads.
- The SCP policy type must be enabled on the root. With `create_organization = false` the module does not enable it for you.
- A target can hold at most five SCPs (the default `FullAWSAccess` counts as one).
- `close_on_deletion` defaults to `false`: destroying an account resource removes it from state and the organization flow, it does not close the AWS account.
- Two OU levels are supported.
- The log archive bucket uses Object Lock. Objects cannot be removed before their retention ends (COMPLIANCE mode: by nobody, including root), and the bucket cannot be deleted while it holds locked objects. Start with GOVERNANCE.
- `security` and the regional parts of `account-baseline` apply to the provider's region only. Call them once per region you use.

## Compliance mapping

Controls are **mapped to** framework references to help you build evidence. This is **not** a compliance certification, and using the module does not make an environment compliant. Verify mappings against the version of each standard you are assessed against. See [docs/compliance-mapping.md](docs/compliance-mapping.md).

## Roadmap

- **v0.1** organization, OUs, accounts, guardrails (done)
- **v0.2** (built, pending real-account testing) `logging` (org CloudTrail, S3 Object Lock, CMK), `security` (GuardDuty, Security Hub, Inspector, Access Analyzer), `identity` (IAM Identity Center), `account-baseline`
- **later** audit-evidence guide for pipelines, optional Control Tower integration

## Develop locally

```bash
terraform fmt -recursive
terraform init -backend=false && terraform validate
terraform test            # needs Terraform >= 1.7 (mock providers)
pre-commit run --all-files
```

Try it against a test organization with [`examples/minimal`](examples/minimal). Expect SCP changes to affect member accounts in the target OU.

<!-- BEGIN_TF_DOCS -->
<!-- END_TF_DOCS -->

## License

Apache-2.0
