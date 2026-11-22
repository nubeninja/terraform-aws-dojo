# AWS Dojo

> Audit-ready AWS landing zone in plain Terraform. Runs on AWS Organizations alone (Control Tower optional), secure by default with every control mapped to CIS, AWS FSBP and NIST 800-53, and built-in audit evidence for who changed what.

**AWS Dojo** (`terraform-aws-dojo`) is a Terraform module that builds a secure multi-account AWS landing zone on AWS Organizations alone. Control Tower is optional. Guardrails are on by default, you opt out, not in.

> **Status: v0.1 (foundation).** Organization, OUs, accounts and an SCP guardrail library. Logging, security services, identity and account baselines land in v0.2. See the [roadmap](#roadmap).

## Why

| Gap in today's options | What AWS Dojo does |
| --- | --- |
| Most Terraform landing zones need Control Tower | Runs on AWS Organizations alone. Control Tower stays optional. |
| Guardrails are opt-in and unmapped | Secure by default. Every control is mapped to a framework reference ([docs](docs/compliance-mapping.md)). |
| Terraform shows what changed, not who approved it | Provides the immutable evidence store and permissions for pipeline evidence (v0.2). |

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

## Scope

**In the module:** organization, OUs, accounts, SCP guardrails. Coming: log archive, security services, identity, account baseline.

**Deliberately out of the module:** Terraform state bootstrap, CI/CD and OIDC setup, networking, workloads. These are separate concerns with their own repos and docs.

## Limitations to know

- SCPs **never apply to the management account**. Keep it empty of workloads.
- The SCP policy type must be enabled on the root. With `create_organization = false` the module does not enable it for you.
- A target can hold at most five SCPs (the default `FullAWSAccess` counts as one).
- `close_on_deletion` defaults to `false`: destroying an account resource removes it from state and the organization flow, it does not close the AWS account.
- Two OU levels are supported in v0.1.

## Compliance mapping

Controls are **mapped to** framework references to help you build evidence. This is **not** a compliance certification, and using the module does not make an environment compliant. Verify mappings against the version of each standard you are assessed against. See [docs/compliance-mapping.md](docs/compliance-mapping.md).

## Roadmap

- **v0.1** organization, OUs, accounts, guardrails
- **v0.2** `logging` (org CloudTrail, S3 Object Lock, CMK), `security` (GuardDuty, Security Hub, Inspector, Access Analyzer), `identity` (IAM Identity Center), `account-baseline`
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
