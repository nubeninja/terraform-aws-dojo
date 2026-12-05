# AWS Dojo handoff

Written 2026-12-05 when the project was paused. Parth plans to replan from scratch. This file records what exists, what is unfinished, what is known to be wrong, and the inputs gathered for the replan. It is a status note, not a design.

State was read from the local folder on 2026-12-05. The `git fetch` in the cloud session failed (no SSH there), so `origin/main` below may be stale. Run `git fetch origin` first and re-check.

## 1. Purpose and the three promises

`terraform-aws-dojo` is a public Terraform module that builds a secure AWS landing zone on AWS Organizations alone. Control Tower is optional. Planned registry name: `nubeninja/dojo/aws`. Owner: Parth Mewada (nubeninja). License: Apache-2.0.

The three promises:
1. Runs on AWS Organizations alone. Control Tower is optional.
2. Secure by default. Every control is mapped to a framework reference.
3. Produces audit evidence (who changed what, who approved which apply).

Promise 3 is not built. See section 5.

## 2. Scope

In:
- Organization, OUs (two levels), accounts, SCP guardrails.
- v0.2 submodules: logging (org CloudTrail, S3 Object Lock, CMK), security (GuardDuty, Security Hub, Inspector, Access Analyzer), identity (IAM Identity Center), account baseline.
- Planned: audit-evidence store and guide.

Out (never add to this module): state backend bootstrap, CI/CD and OIDC setup, networking (TGW, IPAM), workloads. Point to docs or a separate repo.

## 3. Layout and design rules

Layout:
- Root: `main.tf variables.tf outputs.tf versions.tf` wires `organization` and `guardrails`.
- `modules/organization`, `modules/guardrails` (SCP library, 3 policies: core, hardening, region).
- `modules/logging`, `modules/security`, `modules/identity`, `modules/account-baseline` (v0.2, called by the caller with the right provider per account).
- `examples/minimal` (sandbox OU only) and `examples/complete` (two-stage: create accounts, then build in them).
- `tests/*.tftest.hcl` (mock providers, Terraform >= 1.7), `docs/compliance-mapping.md`, `.github/workflows/ci.yml`.

Design rules that were followed:
- No `provider` blocks in the module. `required_providers` plus `configuration_aliases` (`aws` and `aws.management`) for multi-account modules. Multi-region uses the AWS provider v6 per-resource `region` argument, not extra providers.
- `aws >= 6.39` everywhere (needed for `aws_organizations_aws_service_access` and `region`). Terraform >= 1.5 and OpenTofu.
- Dynamic by input: `map(object)` with `for_each`, static labels as keys, computed IDs as values. No hardcoded regions, IDs, names or emails.
- Secure by default, opt out not in. Paid features get an `enable_*` toggle, off by default.
- Cross-variable checks in `lifecycle.precondition`, not variable `validation`.
- Each SCP under 5120 characters, each target under 5 SCPs (FullAWSAccess counts).
- SCPs never apply to the management account. Keep that in the docs.
- Every guardrail needs a toggle, a test and a row in the compliance mapping.
- Wording: "mapped to", never "compliant with" or "certified". No invented control IDs. Unverified IDs stay marked "verify".

Why submodules are not validated alone: logging and security need two provider aliases, so CI validates them through `examples/complete`.

## 4. What is done

History on `main` (per the local `origin/main` ref):
- PR #1: v0.1 plus the v0.2 submodules.
- PR #2: foundation (initial framework commit).
- PR #3: fixes from the first real-organization test. Identity `account_assignments` became a map with static keys. All modules require `aws >= 6.39`. Trusted access is enabled on an adopted org. `security.regions` and `enable_config` were added. Two-stage `examples/complete`.
- PR #4: Apache-2.0 LICENSE. The container's SSH key signed it, though CLAUDE.md says GPG.
- PR #5 ("Feature security"): Phase 1.
  - `guardrail_targets` defaults to `[]`, so nothing attaches to the root (breaking). A `check` warns in the plan.
  - `security.enable_central_enrollment` (off by default): GuardDuty `ALL`, Security Hub central configuration policy on the org root, Inspector member associations. With it off, GuardDuty auto-enables `NEW` accounts only (breaking).
  - Access Analyzer service-linked role is now an `aws_iam_service_linked_role` on `aws.management`, replacing a `local-exec` AWS CLI call. New `create_access_analyzer_service_linked_role` (default `true`).

Last checks run (2026-11-23 and 2026-11-25, Terraform 1.17.2, aws 6.73.0, in the cloud container): fmt, validate, tflint, checkov (101 pass, 10 justified skips) and `terraform test` passed. 32 tests before Phase 1, 37 after. Not re-run on 2026-12-05.

Docs: terraform-docs generates the README blocks, and CI fails on drift. `docs/compliance-mapping.md` exists as a draft.

## 5. What is unfinished

- **No tag and no release.** The README says v0.2 "in progress". The CHANGELOG still lists everything under "Unreleased". The registry has no published version. The `v0.2.0` target was about 8 Dec.
- **No real-organization apply since the fixes.** The only real-org test was the one that produced PR #3. Nothing after it (PR #3 fixes, Phase 1 enrolment, the Access Analyzer role change) has been applied to a real org.
- **OpenTofu tests fail.** OpenTofu 1.10.7 validates, but 4 of 6 test files fail because the mock values are not valid ARNs under tofu. The README claims OpenTofu support, so either fix the mocks or drop the claim.
- **Promise 3 (audit evidence) is unbuilt.** There is no evidence store, no guide, no pipeline-approval capture. The logging module covers "who changed what" at the AWS API level only. "Who approved which apply" has no code or doc. The README sells it anyway.
- **Phase 2 decisions open.** Parth's 7 decisions for Phase 2 (audit-evidence guide, mapping verification) were never answered. The Phase 2 plan document listing them is in the project chat or files. Re-derive them during the replan rather than trusting an old list.
- **Mapping IDs not verified.** `docs/compliance-mapping.md` has 22 rows, and 18 lines carry "verify". Every control ID is unchecked against current standards. CIS control numbers per benchmark version are missing. The CIS PDF needs Parth's CIS account. The DORA/NIS2 note is not written.
- **Repo description over-claims.** The GitHub description and the README tagline say "every control mapped to CIS, FSBP and NIST" and "built-in audit evidence". Neither is true yet. Trim before any publish.
- **Tooling prepared on 28 Nov is most likely gone.** The cloud session prepared a release workflow (`.github/workflows/release.yml`), a docs-sync check (`scripts/check-docs-sync.sh` as a pre-commit hook plus a CI job), CLAUDE.md "Keep in sync" text and a README link. They were never pushed. They are not in the local folder (no `scripts/`, only `ci.yml` in workflows). Treat them as lost and rewrite if wanted. A Claude Code Stop-hook snippet may still sit in the project files under `dojo-tooling/claude-settings-docs-sync.json`.
- **Diagrams are not in the repo properly.** `diagram/aws-dojo-architecture.drawio` and `docs/diagrams/Archive.zip` (with a `.bak` drawio, two `.mmd` files and a README) are untracked. The newer `landing-zone-architecture.drawio` and the audit-evidence flow diagram are in the project files (`phase2-diagram/`, `diagram-architect/`). No exports exist.
- **Local folder is not clean.** On 2026-12-05: branch `feature-security`, HEAD `72e18d4`. Local `main` is 1 commit ahead of and 2 behind `origin/main`. Untracked: `diagram/`, `docs/diagrams/`, `docs/.DS_Store`, `package-lock.json` (empty, delete it). `README.md` shows as modified but the content diff is empty (likely line endings or mode). Commits `72e18d4` and `6dadf81` look like the content squash-merged in PR #5, but verify before deleting the branch.
- **Local CLAUDE.md is older than the project instructions.** The project instructions add the name rule, the docs-sync rule and `aws >= 6.39` text. Reconcile them at replan.
- **Commit signing is inconsistent.** CLAUDE.md says GPG. The container signs with SSH. HEAD shows signature status `E` (cannot be verified in the cloud session). Decide one method.

## 6. Known issues

- **Security Hub CIS and FSBP need AWS Config.** Many controls evaluate Config resources. With `enable_config = false` (the default) those controls fail or show no data. The default hides a real dependency. Either turn Config on when those standards are on, or document the gap next to the toggle.
- **Duplicate organization trail.** If the org already has an organization trail, the `logging` trail bills as an extra copy of management events.
- **Object Lock.** COMPLIANCE mode cannot be undone, and the bucket cannot be deleted while it holds locked objects. Default is GOVERNANCE, 365 days.
- **Enrolment is paid and explicit.** `enable_central_enrollment` and `ALL` GuardDuty cost money. Default is off.
- **SCP basics.** SCPs never apply to the management account. The SCP policy type must already be enabled on the root when `create_organization = false`. Two OU levels only.
- **Regional limits.** Inspector and Access Analyzer run in the home region only. `account-baseline` regional parts apply to the provider's region only.
- **`close_on_deletion` defaults to `false`.** Destroying an account resource does not close the account.
- **Identity Center** must be enabled once by hand, and `identity` must run in its region.

## 7. Inputs for the replan (gathered 2026-12-05)

1. **AWS Config cost.** A cost article argues for a Config recording inclusion list (record only chosen resource types) plus daily recording frequency instead of continuous recording for everything. Keep it opt-in. Trade-off: daily frequency and a narrow list weaken audit evidence (fewer configuration items, coarser history), which cuts against promise 3. If adopted, document exactly what is and is not recorded.
2. **Control Tower council verdict.** Do not stack Control Tower on top of dojo. Only consider an "adopt existing Control Tower" mode after a real test in a CT-enabled org. Ship CT detection (warn when CT is present) and docs first. Do not make CT a dependency.
3. **Open-source and visibility council verdict.** Worth publishing. The differentiators are trust (verified mappings, honest claims, tested against a real org) and promise 3 (audit evidence). The obvious comparison is AWS Landing Zone Accelerator (LZA), so state clearly how dojo differs. For SMBs, brownfield import and submodules that work standalone matter more than a full greenfield stack.

Plain reading: the module has a lot of surface (six modules) and thin proof (one real-org test, unverified IDs, no evidence feature, no release). A replan should shrink the claim or finish promise 3 before it widens anything.

### 7a. Council sessions in detail (project thread, 2026-12-05)

Source: a Claude project thread where Parth ran the llm-council twice. Each run used five advisors and three peer reviewers, with the chairman verdict written by Claude. These are opinions, not tested facts. Every Control Tower and LZA fact below is unverified and stays marked "verify".

**Parth's original ask (15:30 UTC):** build a Terraform module for an AWS landing zone that gives a secure environment for small and medium companies, using only AWS Organizations, for teams that do not want Control Tower's weight or lock-in but still want a governed, auditable multi-account setup. If Control Tower is wanted, either add it later and mix it into the current setup (A), or import an existing Control Tower and fix its security practice (B).

**Council 1: Control Tower path.** Verdict: build neither A nor B before the v0.2.0 tag.
- A (Control Tower on top of a dojo org) is a trap. Control Tower wants to own the Security OU, Log Archive, Audit, org trail and a Config recorder per account, and dojo already builds those. Likely collisions (verify): AWS Config allows one recorder per region per account, and a target can hold at most 5 SCPs (3 dojo SCPs, FullAWSAccess and Control Tower's `aws-guardrails-*` SCPs).
- B (adopt an existing landing zone) fits the promises only as a mode, and only after a real test in a throwaway Control Tower org. Open disagreement: the Expansionist saw B as the big market with Control Tower as top of funnel. The Contrarian and Outsider saw B as a different product, because Control Tower owns those OUs, accounts and StackSets, so Terraform touching them causes drift and "harden their security" has no boundary. Claude sided with the Contrarian until a real test proves otherwise.
- Blind spots from peer review: Security Hub CIS and FSBP need the Config recorder, so `enable_config = false` silently breaks controls (needs a precondition or a docs warning). Most SMBs have an existing org, and Control Tower is one case of that. Nobody tested demand (a GitHub discussion asking who runs Control Tower costs nothing). Control Tower's own CloudTrail and Config may already cover part of promise 3. Nobody questioned the 8 Dec tag date or the 15 Dec post date.
- Detection design (Claude's call): do not detect Control Tower by OU name, because the README example uses a `security` OU and would false-positive. Use the org's trusted service principals instead: check for `controltower.amazonaws.com` in the data the module already reads (verify that it appears). Make it a `check` warning, not a hard failure, since some people will run dojo's SCPs beside Control Tower. Do not publish a name such as `control_tower_mode = "adopt"` yet, because a public API name is a promise.
- Recommendation: before the tag, add a "Using dojo with Control Tower" docs page (marked verify: dojo and Control Tower are alternatives, do not run both, A is unsupported), the detection warning, the `enable_config` guard, and a cost table marking Config, Inspector and StackSet enrolment as cost drivers. Reword the README tagline ("Control Tower optional" implies integration that does not exist). Say "planned", not "supported", in the launch post. After the tag, run one real test in a throwaway Control Tower org, then decide on adopt mode for v0.3.
- Not done: the docs page and detection check were offered as a patch, and Parth had not answered when this was written.

**Council 2: is it worth open-sourcing for visibility.** Verdict: yes, publish, but the module alone will not make Parth famous. Public proof of judgment, published steadily, can.
- A "Control Tower-free" landing zone is not a moat. AWS Landing Zone Accelerator (LZA) is free, AWS-backed and has a deployment option without Control Tower (verify). The first public question will be "why not LZA?", and "Terraform, not CDK" is a thin answer.
- Trust is the whole game. A landing zone has the largest blast radius in an AWS estate, and nobody points a three-week-old, solo, AI-assisted v0.2 at a management account. One broken apply after a public post costs more than many stars earn.
- Promise 3 (audit evidence) is the real differentiator and has no code. SMBs want to pass SOC 2 or a customer questionnaire, and the landing zone is only the means. Evidence should feed tools like Vanta and Drata, not compete with them.
- Clash: the Expansionist wanted to go wider (control mapping as JSON, archsmith as an evidence diagram generator, an AI deploy skill). All three reviewers rated that the biggest blind spot, since two promises are unbuilt and nothing has been re-applied.
- Blind spots: brownfield and piecemeal use (most SMBs have an org already; `create_organization = false` is a good default, but an import guide, standalone submodules and an upgrade promise with `moved` blocks and semver are missing); interview defensibility (every line must be explainable from memory); third-party vetting basics (signed tags, `SECURITY.md`, a support statement); defining "famous" (a senior role, consulting leads and talks need different artifacts); cadence beats a launch (steady write-ups, an AWS Community Builder application, meetup talks); focus (dojo and archsmith compete for the same evenings, so pick one flagship for 2027).
- Claude's recommendation: keep building dojo. Reframe it from "secure landing zone" to "audit-ready AWS Organizations for small teams". Stop launching it as a product and use it as proof behind write-ups (real-org bugs, why each SCP exists, what skipping Control Tower costs). Fix the README tagline now. Measure success as three people outside Parth's network applying it to a real org and opening an issue within 60 days, not as stars.
- First action in both councils: do a clean apply of current `main` from an empty test org, screen-recorded. If it is not clean by 12 Dec, move the 15 Dec post and make the recording and the bugs found the post itself. If the apply slips, tag v0.1.x or move the tag date.
- Sources cited: LZA deployment options (docs.aws.amazon.com/solutions/latest/landing-zone-accelerator-on-aws/deployment-options.html), HashiCorp validated pattern for an AWS landing zone with Terraform, Gruntwork `terraform-aws-control-tower`, MitocGroup `terraform-aws-landing-zone`.

Also fix before any public post: OpenTofu is claimed but 4 of 6 test files fail (section 5).

## 8. Related repo: archsmith

Separate public repo `nubeninja/archsmith`, a Claude Code plugin that builds draw.io AWS diagrams. Local clone: `~/code/poc/archsmith`. Handoff in the project files: `archsmith-handoff.md`. The market is crowded (including an AWS Labs plugin), so it needs a distinct angle. It is not part of this module. Keep it out of this repo.

## 9. Cloud-container quirks (Claude Code sessions)

- `registry.terraform.io` is blocked by the proxy. Download Terraform and provider zips from `releases.hashicorp.com` and use a `filesystem_mirror` in the CLI config.
- terraform-docs and tflint download from GitHub releases. checkov works via pip.
- SSH is not available in the cloud session, so `git fetch` over the SSH remote fails there. A stale local `origin/main` can show only "Initial commit". Fetch from your Mac.
- Do not commit `.terraform.lock.hcl` (gitignored).
- `.claude/` cannot be written remotely.
- Rules still in force: Claude never commits or pushes for Parth, never runs apply or destroy, and prepares files only.

## 10. Suggested restart order

1. On the Mac: `git fetch origin`, confirm `main` has PR #5, clean up the local branch and untracked files, commit this file.
2. Decide the one-line claim for the repo and trim the README tagline and GitHub description to match.
3. Decide whether to finish promise 3 or drop it from the claims.
4. Run one real-org apply of the current `main` in a test org. Fix what breaks.
5. Verify the 22 mapping rows, then tag.
