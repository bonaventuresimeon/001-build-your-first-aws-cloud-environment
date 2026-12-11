# Release acceptance criteria — 001: Build Your First AWS Environment

A release is accepted only when the applicable evidence is attached to this repository and independently reviewed.

## First-environment readiness

- [ ] AWS account owner confirms account access and primary contact details.
- [ ] Root-user multi-factor authentication (MFA) is enabled and root credentials are safeguarded.
- [ ] A separate administrative identity is used for normal work; temporary credentials and least privilege are preferred.
- [ ] A cost budget and email alert thresholds are configured before live resource creation.
- [ ] The operator understands that budget alerts are notifications, not hard spending caps.
- [ ] The approved AWS Region and expected account ID are independently confirmed.
- [ ] No credentials, access keys, MFA codes, tokens, or account secrets are committed to GitHub.

## Source and architecture

- [ ] CloudFormation JSON parses.
- [ ] CloudFormation linter reports no blocking findings.
- [ ] VPC address space and all subnet CIDRs are valid, non-overlapping, and inside the VPC range.
- [ ] Two explicit AWS Availability Zone parameters are supplied and CloudFormation rejects selecting the same zone twice.
- [ ] Public-routing subnets span two distinct Availability Zones.
- [ ] Isolated application subnets span the same two Availability Zones.
- [ ] No subnet automatically assigns public IPv4 addresses.
- [ ] Public route table routes IPv4 internet traffic through the Internet Gateway.
- [ ] Both private route tables have no general internet default route.
- [ ] S3 Gateway Endpoint is associated with both private route tables.
- [ ] Workload security group starts with no ingress and no egress rules.
- [ ] The default parameter `EnableWebServer` is `false`, so a network-only build creates no EC2 instance or dedicated public IPv4 address.
- [ ] If enabled, exactly one optional EC2 instance, one web security group, one IAM role, and one instance profile are created; partial optional resource sets are rejected.
- [ ] Optional web-server ingress is HTTP TCP 80 only; no inbound SSH rule exists.
- [ ] Optional web-server egress is HTTPS TCP 443 only.
- [ ] The optional instance uses an AWS-published Amazon Linux 2023 AMI parameter and the t3.micro default (or explicitly allowed t3.small).
- [ ] The optional instance attaches AmazonSSMManagedInstanceCore through an EC2 role and is managed through Systems Manager Session Manager.
- [ ] IMDSv2 is required; the optional root volume is encrypted 8 GiB gp3 and DeleteOnTermination is true.
- [ ] Optional server tags propagate to its EBS volume for cleanup inventory.
- [ ] No NAT Gateway, database, load balancer, Elastic IP allocation, or paid interface endpoint is created.
- [ ] All persistent/taggable release resources carry the unique PortfolioSequence and ReleaseId tags.
- [ ] No credentials, private keys, tokens, or account-specific secrets are committed.

## Local Linux verification

- [ ] Ubuntu/Linux environment and required tool versions are recorded.
- [ ] Bash syntax checks pass for deployment, plan cancellation, live verification, teardown, cleanup audit, and tests.
- [ ] CloudFormation structural validator passes.
- [ ] All Node architecture tests pass.
- [ ] Mock AWS deployment safety tests pass for local-only mode, default network-only planning, explicit optional web-server planning, account matching, exact change-set resource scope, reviewed execution, typed ARN confirmation, and charge acknowledgement.
- [ ] Mock AWS cancellation tests pass for read-only preflight, change-set ownership, exact ARN confirmation, and removal of the empty stack placeholder.
- [ ] Fresh local run output is recorded in evidence.

## Continuous integration

- [ ] GitHub Actions runs on Ubuntu.
- [ ] Shell syntax validation passes for all operational scripts and tests.
- [ ] Structural validation passes.
- [ ] Architecture tests pass.
- [ ] JSON parsing passes.
- [ ] cfn-lint passes.
- [ ] The exact commit and successful workflow run are linked in the release record.

## AWS service-side validation

- [ ] AWS CloudFormation validate-template succeeds in the selected Region.
- [ ] At least two suitable standard Availability Zones are available to the account.
- [ ] The non-executed change set is inspected and approved.
- [ ] Authenticated account ID and Region match the separately approved values.
- [ ] Deployment identity uses least privilege and federated credentials.

## Live network acceptance

- [ ] Stack reaches CREATE_COMPLETE.
- [ ] Four subnets exist across two distinct Availability Zones.
- [ ] Each subnet has the intended CIDR and does not auto-assign public IPv4.
- [ ] Route-table associations match the architecture.
- [ ] Public route table has the Internet Gateway IPv4 default route.
- [ ] Private subnets have no general internet default route.
- [ ] S3 Gateway Endpoint is available and attached to both private route tables.
- [ ] Workload security group has empty ingress and egress rules.
- [ ] The live verifier passes against actual AWS APIs for the network-only build.
- [ ] If enabled, the optional instance is running, its public HTTP page responds, Systems Manager reports it Online, inbound SSH remains disabled, IMDSv2 is required, and its EBS root volume is encrypted.
- [ ] No out-of-scope billable resource is created.
- [ ] Redacted AWS CLI outputs and screenshots are recorded.

## Mandatory live-lab evidence chain

The live AWS lab is a non-negotiable acceptance gate. A mock AWS CLI, unit test, template diagram, console mock-up, or screenshot of source code is not evidence that the AWS environment was deployed. Evidence must be produced by the real AWS account and Region used for the lab.

- [ ] Record UTC start/end time, source commit SHA, AWS Region, stack name, stack ID, and a masked account identifier in the evidence manifest.
- [ ] Attach actual AWS CLI output and exit code for aws sts get-caller-identity (with the account number masked before publication) and aws cloudformation validate-template.
- [ ] Attach the non-executed CloudFormation change-set description showing planned resource types/actions and the operator review/approval record.
- [ ] Attach the actual stack CREATE_COMPLETE result and describe-stack-resources output from AWS, not a fabricated or replayed response.
- [ ] Attach live describe-vpcs, describe-subnets, describe-route-tables, describe-vpc-endpoints, and describe-security-groups output proving deployed network state and route/security boundaries.
- [ ] Attach console screenshots at important live stages: account/Region context (secrets masked), change-set review, stack status, VPC/subnet/route/endpoint/security-group resources, verification result, and teardown result.
- [ ] If the optional EC2 workload is approved and enabled, attach real EC2 instance and EBS details, proof of encrypted storage and IMDSv2 requirement, SSM managed-node status Online, successful HTTP response, and confirmation that no inbound SSH rule exists.
- [ ] Attach output and exit code from scripts/verify-deployment.sh and scripts/audit-cleanup.sh, plus post-teardown CloudFormation resource history and residual-resource inventory.
- [ ] Hash every evidence log, JSON export, and screenshot with SHA-256; include file names, hashes, timestamps, source commit, and tool versions in the evidence manifest.
- [ ] An independent reviewer verifies that outputs came from the declared AWS account and Region, match the project commit, and prove each acceptance item before signing off.

Do not mark live-lab acceptance complete until the complete evidence chain above is present in the repository and independently verified. Redact access credentials, MFA codes, tokens, private keys, and full AWS account identifiers; do not redact resource properties needed to verify the architecture.

## Change-set cancellation

- [ ] An abandoned plan is identified as a CloudFormation REVIEW_IN_PROGRESS placeholder.
- [ ] Cancellation confirms the expected account, Region, stack, exact change-set ARN, and release ownership tags.
- [ ] Cancellation refuses deployed stacks or any placeholder with resource records.
- [ ] The change set is deleted before the empty placeholder stack is deleted.
- [ ] The placeholder stack reaches DELETE_COMPLETE and the result is recorded.

## Teardown and cost

- [ ] Deployed stack deletion is explicitly approved.
- [ ] CloudFormation deletion completes.
- [ ] CloudFormation resource records show DELETE_COMPLETE; retained or skipped resources are investigated.
- [ ] VPC, subnet, route, endpoint, security-group, compute, storage, network interface, and Elastic IP residual-resource checks are recorded.
- [ ] Resource Groups Tagging API reports no remaining resources carrying the release ID.
- [ ] Billing impact is reviewed after the provider reporting delay.
- [ ] No unrelated account resources are deleted.

## Independent reproduction and governance

- [ ] Independent reviewer performs a fresh Linux clone and test run.
- [ ] Reviewer confirms no undocumented prerequisites.
- [ ] Security and cost controls are reviewed.
- [ ] GitHub Discussions settings and categories are verified if enabled.
- [ ] GitHub Sponsors profile eligibility is independently confirmed before funding links are added.
- [ ] Final release owner signs off.

A source-code pass is not a live AWS deployment. A successful deployment is not complete until operational verification and cleanup evidence are available.

## Beginner-facing implementation explanations

- [ ] README links the portfolio-wide code explanation standard and this release's implementation guide.
- [ ] Every Bash script explains its purpose, reason for existing, inputs, outputs, side effects, safety checks, and failure behavior.
- [ ] Every source-bearing file appears in docs/implementation-guide.md.
- [ ] CloudFormation template Metadata explains all 17 logical resource IDs and why each exists.
- [ ] JSON remains valid; explanations do not rely on invalid JSON comments.
- [ ] Node.js validator and tests explain what they check and what they cannot prove.
- [ ] GitHub Actions steps explain their reason for running and their permission boundary.
- [ ] The portfolio community script explains its GitHub side effects and approval requirements.
- [ ] Documentation contains no active instructions for removed PowerShell scripts or the earlier EC2 architecture.
- [ ] A beginner can follow the run order, identify which commands make AWS API calls, and distinguish planning from resource creation.