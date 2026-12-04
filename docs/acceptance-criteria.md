# Acceptance criteria

## Static / local
- [ ] CloudFormation JSON parses.
- [ ] Required VPC, subnet, gateway, route-table, endpoint, and security-group resources exist.
- [ ] Public subnet default route points to the Internet Gateway.
- [ ] Private subnet has no general internet default route.
- [ ] Private subnet has an S3 gateway endpoint.
- [ ] Security group has no ingress rules.
- [ ] EC2 is disabled by default and conditional.
- [ ] Optional EC2 requires IMDSv2 and an SSM instance role.
- [ ] No credentials, private keys, or account-specific identifiers are committed.
- [ ] Local validator and automated tests pass.

## AWS service-side / live
- [ ] AWS CloudFormation validate-template succeeds in the chosen Region.
- [ ] Budget and actual/forecasted alerts are configured and verified.
- [ ] Deployment succeeds only after explicit cost approval.
- [ ] VPC, subnet, route, endpoint, and security-group state matches the design.
- [ ] If enabled, EC2 is managed through Systems Manager with no inbound SSH.
- [ ] Cleanup succeeds and no unintended billable resources remain.

## Independent reproduction
- [ ] Fresh clone on a clean machine.
- [ ] Follow setup instructions without undocumented steps.
- [ ] Run tests from scratch and preserve command output.
- [ ] Reproduce deployment only with a separately approved AWS account/session.
- [ ] Reviewer signs off the evidence and security/cost controls.

A project is not COMPLETE until all applicable criteria have evidence. A local static pass alone is not completion.
