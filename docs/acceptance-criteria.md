# 001: Secure AWS Network Foundation — acceptance criteria

## Linux static / local validation
- [ ] Ubuntu/Linux environment and required tool versions recorded.
- [ ] CloudFormation JSON parses.
- [ ] Bash deployment and teardown scripts pass `bash -n`.
- [ ] Mock-AWS safety tests pass for dry-run, cost acknowledgement, teardown confirmation, and IAM capability.
- [ ] Dry-run deployment completes without creating resources.
- [ ] Deployment refuses execution without explicit cost acknowledgement.
- [ ] Teardown refuses execution without exact stack-name confirmation.
- [ ] Required VPC, subnet, gateway, route-table, endpoint, and security-group resources exist.
- [ ] Public subnet default route points to the Internet Gateway.
- [ ] Private subnet has no general internet default route.
- [ ] Private subnet has an S3 gateway endpoint.
- [ ] Security group has no ingress rules.
- [ ] EC2 is disabled by default and conditional.
- [ ] Optional EC2 requires IMDSv2 and an SSM instance role.
- [ ] No credentials, private keys, or account-specific identifiers are committed.
- [ ] Local validator and automated tests pass.

## CI
- [ ] GitHub Actions runs on `ubuntu-latest`.
- [ ] Bash syntax validation passes.
- [ ] CloudFormation structural validator passes.
- [ ] Automated Node.js tests pass.
- [ ] Python JSON validation passes.

## AWS service-side / live
- [ ] AWS CloudFormation validate-template succeeds in the chosen Region.
- [ ] Budget and actual/forecasted alerts are configured and verified.
- [ ] Deployment succeeds only after explicit cost approval.
- [ ] VPC, subnet, route, endpoint, and security-group state matches the design.
- [ ] If enabled, EC2 is managed through Systems Manager with no inbound SSH.
- [ ] Cleanup succeeds and no unintended bilAWS environmentle resources remain.

## Community and sponsorship
- [ ] GitHub Discussions feature is enabled and categories are configured.
- [ ] GitHub Sponsors eligibility/profile is verified.
- [ ] Repository funding link or `.github/FUNDING.yml` is valid and tested where eligible.

## Independent reproduction
- [ ] Fresh clone on a clean Linux machine.
- [ ] Follow setup instructions without undocumented steps.
- [ ] Run tests from scratch and preserve command output.
- [ ] Reproduce deployment only with a separately approved AWS account/session.
- [ ] Reviewer signs off the evidence and security/cost controls.

A deployment is not COMPLETE until all applicable criteria have evidence. A local static pass alone is not completion.
