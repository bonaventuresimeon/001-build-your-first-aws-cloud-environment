# 001: Build Your First AWS Environment — QA report

**Delivery status:** SOURCE IMPLEMENTATION IN PROGRESS — NOT LIVE-VALIDATED  
**Project scope:** first AWS account readiness, secure two-AZ network, optional EC2 demonstration workload, verification, and cleanup  
**Execution baseline:** Ubuntu/Linux, Bash, Python 3, Node.js 24, AWS CLI v2

## Repository and revision status

- Default branch: `main`, last verified at `c66f60383a8ec1833c40169bb8c1034bec8e228a`.
- Active development branch: `work/001-first-aws-environment-20261211`, current QA-report commit `66d43849c91b7a7f3122c2a337717d285ffaf5dd`.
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

## Validation status

**Current work-branch source has not yet completed an end-to-end local test run or hosted CI.** The following results must not be confused with validation of the new optional EC2 implementation:

- An earlier source baseline on `main` at commit `c527f7983bbd9dc56503fb80a5bd85e99c03f498` had local Bash syntax parsing, the structural validator, 10 Node architecture tests, and CloudFormation JSON parsing reported as passing. Those results predate the optional workload and do not certify this work branch.
- During the current branch review, the CloudFormation template was parsed as JSON and its 21 resource declarations (17 base + 4 conditional) were inspected. This is not a successful test-run record.
- A separate source-structure audit of the current template passed: the 17 base resources and four conditionally gated web resources were present; `EnableWebServer` defaulted to false; the optional resources shared the `CreateWebServer` condition; the server security group declared HTTP 80 ingress and HTTPS 443 egress only; the IAM role referenced `AmazonSSMManagedInstanceCore`; IMDSv2 was required; the root volume was encrypted 8 GiB gp3 with termination deletion and tag propagation; and the user data enabled SSM Agent and Apache. This was a direct JSON/source inspection, not execution of the repository's validator or unit tests.
- The GitHub repository's Actions workflow is designed to run on pushes to `main` and pull requests targeting `main`. It is not currently available because of the billing restriction. No run has been rerun.

Outstanding checks for this branch:

- [ ] Run Bash syntax checks on the current branch.
- [ ] Run the current Node structural validator and all architecture tests.
- [ ] Run both mock AWS safety suites in a clean Linux environment.
- [ ] Run ShellCheck and cfn-lint.
- [ ] Obtain a successful hosted CI run after the Actions billing restriction is resolved.
- [ ] Perform AWS CloudFormation service-side template validation in an approved account and Region.
- [ ] Only after separate authorization, deploy either the network-only plan or an explicitly cost-approved optional web-server plan.
- [ ] Capture live subnet, route, endpoint, security-group, SSM, HTTP, instance, and volume evidence appropriate to the selected plan.
- [ ] Complete an approved teardown and residual-resource/billing review.
- [ ] Obtain an independent fresh-clone reproduction and QA sign-off.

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
