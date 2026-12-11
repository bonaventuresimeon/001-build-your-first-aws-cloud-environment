# 001: Build Your First AWS Environment — QA report

**Delivery status:** SOURCE IMPLEMENTATION IN PROGRESS — NOT LIVE-VALIDATED  
**Project scope:** first AWS account readiness, secure two-AZ network, optional EC2 demonstration workload, verification, and cleanup  
**Execution baseline:** Ubuntu/Linux, Bash, Python 3, Node.js 24, AWS CLI v2

## Repository and revision status

- Default branch: `main`, last verified at `c66f60383a8ec1833c40169bb8c1034bec8e228a`.
- Active development branch: `work/001-first-aws-environment-20261211`; all unreleased AWS source and documentation changes remain on this branch.
- All current AWS source changes described below are on the work branch only. They have not been merged into `main`.
- GitHub Actions is currently blocked by the unpaid-billing restriction reported by the repository owner. No additional Actions run has been deliberately triggered, and no pull request has been opened.

## Current implementation on the work branch

### Default network foundation

- CloudFormation defines one VPC with CIDR `10.20.0.0/16`.
- Four subnets span two distinct Availability Zones: two public-routing subnets and two private subnets.
- Public-routing subnets use an Internet Gateway default route; automatic public IPv4 assignment remains disabled.
- Private subnets have separate route tables and no general internet default route.
- An S3 Gateway VPC Endpoint is associated with both private route tables.
- The baseline workload security group has no ingress and no egress rules.
- NAT Gateways, databases, load balancers, Elastic IP allocations, and paid interface endpoints remain excluded.

### Optional first workload

- The template has an `EnableWebServer` parameter that defaults to `false`; the default plan stays network-only.
- When explicitly enabled at planning time with `--with-web-server`, CloudFormation adds exactly four conditional resources: one Amazon Linux 2023 EC2 web server, its dedicated security group, an EC2 IAM role, and an instance profile.
- The server is placed in public subnet A, uses a public IPv4 address, and serves a basic HTTP learning page on TCP 80.
- Inbound SSH is not enabled. The server uses the AWS-managed `AmazonSSMManagedInstanceCore` policy and Systems Manager Session Manager, with outbound TCP 443.
- IMDSv2 is required. The 8 GiB gp3 root volume is encrypted, deleted on termination, and receives release tags for cleanup inventory.
- The optional server is a learning example, not a production website. It is disabled by default because EC2, EBS, data transfer, and public IPv4 usage can incur charges.

### Documentation and safeguards

- The beginner guide covers account security, IAM, MFA, cost budgets, VPC concepts, CloudFormation, verification, and cleanup.
- The implementation, architecture, operations, cost, AWS reference, and acceptance documents have been extended to explain the optional workload and its limits.
- The deployment script accepts the web-server flag only with `--plan`, requests `CAPABILITY_IAM`, and allows only the exact base resource set or the base plus all four optional resources.
- The live verifier has conditional checks for EC2 state, HTTP page reachability, SSM Online status, security-group rules, IMDSv2, and encrypted EBS storage when the optional server exists.

## Current-source validation

**Source revision tested:** `c45fe418c75c09e21284e3750059eda269cad080`. All commits after this source snapshot on the current work branch change only documentation or evidence files; the CloudFormation template, scripts, and tests remain unchanged and match the tested source revision.

Checks executed on the Phamous Windows workstation on December 11, 2026:

| Check | Result | Notes |
|---|---|---|
| CloudFormation JSON parsing | **PASS** | Python 3.14.7 `json.tool` parsed the current 21-resource template. |
| Structural validator | **PASS** | `scripts/validate-template.mjs` checked two-AZ network, subnet addressing, routing, S3 endpoint, deny-all baseline group, optional SSM web server, IMDSv2, release tags, and cost-scope controls. |
| Node architecture tests | **PASS — 14/14** | All 14 tests passed, including the four optional web-server behavior/security cases. |
| Bash syntax | **PASS** | Git for Windows Bash parsed `deploy.sh`, `cancel-change-set.sh`, `verify-deployment.sh`, `destroy.sh`, `audit-cleanup.sh`, `test-safety-guards.sh`, and `test-cancel-change-set.sh`. |
| Mock AWS deployment safety suite | **PASS** | Fake AWS CLI only; covered default local validation, account matching, default network-only planning, explicit optional web-server planning, exact change-set resource scope, ownership tags, cost acknowledgement, and typed ARN execution. |
| Mock AWS cancellation suite | **PASS** | Fake AWS CLI only; covered preflight, exact ARN confirmation, `REVIEW_IN_PROGRESS` ownership, change-set removal, and empty placeholder-stack cleanup. |
| ShellCheck | **NOT RUN** | Pinned v0.11.0 temporary archive download did not complete at the expected size/checksum; the partial file was deleted. |
| cfn-lint | **NOT RUN** | Temporary uvx attempt for pinned v1.62.0 stalled during package resolution; runner and cache were removed. |

**Environment qualification:** these are real local test executions, but they were performed on Windows using Git for Windows Bash and Python 3.14.7. The workstation's WSL launcher cannot mount its missing Ubuntu virtual disk. Do not label these results as an Ubuntu/Linux-runner pass. The clean Linux verification gate remains open.

The raw command summary, tool versions, exit codes, environment qualification, and limits are recorded in [the dated local validation evidence](../evidence/local-validation-20261211T0754Z.md).

## Continuous integration

The latest observed GitHub Actions run is [run 47428124161](https://github.com/bonaventuresimeon/001-build-your-first-aws-cloud-environment/actions/runs/47428124161), against `main` commit `c66f60383a8ec1833c40169bb8c1034bec8e228a`. It concluded `failure` before a runner was assigned (`runner_id=0`, no workflow steps reported). The repository owner has reported an unpaid-billing restriction affecting Actions. The current work branch has not been pushed to `main`, a pull request has not been opened, and no new hosted workflow run has been triggered.

## Remaining acceptance gates

- [ ] Execute the current-source test suite on a clean Ubuntu/Linux host.
- [ ] Run ShellCheck against all operational scripts and mock tests.
- [ ] Run cfn-lint against the 21-resource CloudFormation template.
- [ ] Obtain a successful GitHub-hosted CI run tied to the final reviewed commit after the Actions billing restriction is resolved.
- [ ] Run AWS CloudFormation service-side template validation in an approved account and Region.
- [ ] Only after separate authorization, deploy either the network-only plan or an explicitly cost-approved optional web-server plan.
- [ ] Capture redacted AWS resource, route, endpoint, security-group, SSM, HTTP, instance, and volume evidence applicable to the selected plan.
- [ ] Complete an approved teardown and residual-resource/billing review.
- [ ] Obtain independent fresh-clone reproduction and QA sign-off.

## GitHub Discussions and sponsorship

- GitHub's repository setting `has_discussions` is **true** (verified December 11, 2026).
- The live category manager shows Announcements (restricted/maintainer-only), General, Ideas, Polls, Q&A (answers enabled), and Show and tell.
- The repository contains category-form files for General, Ideas, Q&A, and Show and tell. No auto-generated welcome post or announcement was published.
- The repository-level GitHub Sponsorships feature checkbox is **On**.
- `SUPPORT.md` contains the maintainer's Skrill recipient email, `biwunor@gmail.com`. Skrill's official help confirms a personal wallet can receive a Skrill-to-Skrill transfer using the registered email address or phone number.
- Two signed-in Skrill tabs were inspected in Firefox; both were on account-settings pages. No public, account-specific Skrill HTTPS payment/profile URL was found.
- GitHub requires custom values in `.github/FUNDING.yml` to be complete HTTP(S) URLs. A `mailto:` value is not a valid custom funding link. The invalid file has been removed on this work branch; it remains on `main` until the work branch can be merged.
- The public GitHub Sponsors profile route redirected to the signup flow. The maintainer's personal Sponsors application, 2FA, payout/bank information, tax form, and GitHub approval have not been verified; no active GitHub Sponsors profile URL is advertised.
- The Sponsor button's direct Skrill link remains pending a verified public HTTPS URL.

## Execution and safety boundary

No AWS credentials were used for this branch work. No AWS API planning, CloudFormation change set, stack creation, EC2 launch, resource modification, resource deletion, or billable cloud usage was initiated. The optional web server is only code in the template and remains disabled by default.

## Release decision

**NOT READY FOR PRODUCTION RELEASE.** The source design and community settings are in place, but current-source tests, hosted CI, AWS service-side validation, an approved deployment, operational verification, cleanup evidence, and independent review remain outstanding.
