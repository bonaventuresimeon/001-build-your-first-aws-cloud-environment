# 001: Build Your First AWS Environment — QA report

**Delivery status:** SOURCE IMPLEMENTATION IN PROGRESS — NOT LIVE-VALIDATED  
**Project scope:** first AWS account readiness, secure two-AZ network, optional EC2 demonstration workload, verification, and cleanup  
**Execution baseline:** Ubuntu/Linux, Bash, Python 3, Node.js 24, AWS CLI v2

## Repository and revision status

- Default branch: main, last verified at 97fbb7776c6cd88007605f786a65856cdad68150.
- Active AWS implementation branch: work/001-first-aws-environment-20261211; the 21-resource CloudFormation source, scripts, and operational changes remain unmerged on this branch.
- The GitHub Sponsors mapping and current community/support documentation have been synchronized to main; this did not merge the AWS implementation.
- GitHub Actions runs automatically triggered by main-branch documentation commits have failed without exposing workflow steps or job logs. The owner-reported unpaid-billing restriction remains a suspected blocker, not a root cause confirmed in retrieved run data. No pull request has been opened for the AWS source work.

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

**Exact fresh-clone revision tested:** e560c471ac8ba4ed428bd11f42b57253c941dc38. The CloudFormation template, scripts, and tests at this commit are identical to their source revision at c45fe418c75c09e21284e3750059eda269cad080; subsequent commits on this branch have changed only documentation and evidence.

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

**Environment qualification:** these are real local test executions, performed on Windows using Git for Windows Bash and Python 3.14.7. Ubuntu-24.04 and Ubuntu are registered WSL distributions, but neither has produced a usable Linux shell; the Ubuntu-24.04 LocalState folder has no visible rootfs content and WSL commands did not return. Do not label these results as an Ubuntu/Linux-runner pass. Clean Linux verification remains open.

The original validation record is in evidence/local-validation-20261211T0754Z.md. The fresh-clone repeat run, exact command transcript, exit code, and SHA-256 are in evidence/local-validation-20261211T0839Z.md and evidence/local-validation-20261211T0839Z.log.

## Continuous integration

The latest observed GitHub Actions run is [run 48747557406](https://github.com/bonaventuresimeon/001-build-your-first-aws-cloud-environment/actions/runs/48747557406), created December 11, 2026 at 08:44 UTC against main commit 97fbb7776c6cd88007605f786a65856cdad68150. Its Linux and CloudFormation validation job concluded failure; the Jobs API returned an empty steps array, and the job-log endpoint returned no downloadable log. GitHub did not expose a root-cause message in the retrieved job data. The repository owner previously reported an unpaid-billing restriction affecting Actions, which remains an unresolved suspected blocker. The active development work branch has not been merged, and no PR has been opened for the source changes.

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
- Firefox showed the GitHub Sponsors dashboard confirmation: **Your GitHub Sponsors profile was approved and is now public.** The profile route is https://github.com/sponsors/bonaventuresimeon; the page displayed the profile heading and introduction. Screenshots and SHA-256 hashes are preserved in evidence/screenshots/ and evidence/github-community-verification-20261211.md.
- The default-branch .github/FUNDING.yml now contains github: bonaventuresimeon, replacing the invalid mailto: custom funding entry. GitHub's Sponsor button now maps to the approved profile on main.
- GitHub Sponsors approval and publication are verified in Firefox on December 11, 2026. The signed-in dashboard displayed: Your GitHub Sponsors profile was approved and is now public. Public profile URL: https://github.com/sponsors/bonaventuresimeon. The owner profile and checkout preview pages rendered. The checkout preview displayed a selected $1,000/month tier; no payment was submitted. A separate private-window attempt remained blank, so anonymous third-party rendering/payment is not claimed.
- Skrill remains available as a manual Skrill-to-Skrill transfer method via the registered email in SUPPORT.md; there is no verified public Skrill HTTPS checkout URL, so it is not advertised as a custom funding link.

## AWS Region decision

- Portfolio-wide default selected on December 11, 2026: **US East (N. Virginia), us-east-1**. The decision and regional exceptions are documented in [region-strategy.md](region-strategy.md).
- The local AWS CLI profile project001-live has its Region field set to us-east-1.
- Browser-based aws login has opened the AWS sign-in endpoint, but the page has not rendered/completed authentication. No caller identity is available yet.
- No AWS service-side validation, change set, stack creation, or billable resource operation has been started.

## Execution and safety boundary

An actual AWS CLI identity check was attempted with aws sts get-caller-identity and returned NoCredentials (exit code 253); AWS CLI had no profile, access key, secret key, or Region configured. No AWS credentials were used for this branch work. No AWS API planning, CloudFormation change set, stack creation, EC2 launch, resource modification, resource deletion, or billable cloud usage was initiated. The optional web server is only code in the template and remains disabled by default.

## Release decision

**NOT READY FOR PRODUCTION RELEASE.** The source design and community settings are in place, but current-source tests, hosted CI, AWS service-side validation, an approved deployment, operational verification, cleanup evidence, and independent review remain outstanding.