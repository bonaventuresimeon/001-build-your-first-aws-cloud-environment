# Release acceptance criteria — 001 AWS Network Foundation

A release is accepted only when the applicable evidence is attached to this repository and independently reviewed.

## Source and architecture

- [ ] CloudFormation JSON parses.
- [ ] VPC address space and all subnet CIDRs are non-overlapping and valid.
- [ ] Public ingress subnets span two distinct Availability Zones.
- [ ] Isolated application subnets span the same two Availability Zones.
- [ ] Public route table routes IPv4 internet traffic through the Internet Gateway.
- [ ] Both private route tables have no general internet default route.
- [ ] S3 gateway endpoint is associated with both private route tables.
- [ ] Workload security group starts with no ingress and no egress rules.
- [ ] No compute, NAT Gateway, database, load balancer, Elastic IP, or paid interface endpoint is present in this foundation stack.
- [ ] No credentials, private keys, tokens, or account-specific secrets are committed.

## Local Linux verification

- [ ] Ubuntu/Linux environment and tool versions recorded.
- [ ] Bash syntax checks pass for deployment, teardown, and safety tests.
- [ ] CloudFormation structural validator passes.
- [ ] All Node architecture tests pass.
- [ ] Mock AWS safety tests pass for local-only mode, plan mode, cost acknowledgement, account matching, and teardown confirmation.
- [ ] Fresh local run output is recorded in evidence.

## Continuous integration

- [ ] GitHub Actions runs on Ubuntu.
- [ ] Shell syntax validation passes.
- [ ] Structural validation passes.
- [ ] Architecture tests pass.
- [ ] JSON parsing passes.
- [ ] The exact commit and successful workflow run are linked in the release record.

## AWS service-side validation

- [ ] AWS CloudFormation validate-template succeeds in the selected Region.
- [ ] At least two Availability Zones are available to the account.
- [ ] The non-executed change set is inspected and approved.
- [ ] Deployment identity uses least privilege and federated credentials.
- [ ] Authenticated account ID and Region are confirmed before execution.

## Live network acceptance

- [ ] Stack reaches CREATE_COMPLETE or UPDATE_COMPLETE.
- [ ] Four subnets exist across two distinct Availability Zones.
- [ ] Route-table associations match the architecture.
- [ ] Private subnets have no general internet default route.
- [ ] S3 gateway endpoint is attached to both private route tables.
- [ ] Workload security group has empty ingress and egress rules.
- [ ] No out-of-scope billable resource is created.
- [ ] Redacted AWS CLI outputs and screenshots are recorded.

## Teardown and cost

- [ ] Temporary stack deletion is explicitly approved.
- [ ] CloudFormation deletion completes.
- [ ] Stack absence is verified.
- [ ] VPC, subnet, route, endpoint, security-group, and other residual-resource checks are recorded.
- [ ] Billing impact is reviewed after reporting delay.
- [ ] No unrelated account resources are deleted.

## Independent reproduction and governance

- [ ] Independent reviewer performs a fresh Linux clone and test run.
- [ ] Reviewer confirms no undocumented prerequisites.
- [ ] Security and cost controls are reviewed.
- [ ] GitHub Discussions settings and categories are verified if enabled.
- [ ] GitHub Sponsors profile eligibility is independently confirmed before funding links are added.
- [ ] Final release owner signs off.

A source-code pass is not a live AWS deployment. A successful deployment is not complete until operational verification and cleanup evidence are available.
