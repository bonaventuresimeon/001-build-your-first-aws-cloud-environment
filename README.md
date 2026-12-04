# 001 — Build Your First AWS Cloud Environment

**Track:** Cloud Engineering  
**Status:** IN PROGRESS — LOCAL IMPLEMENTATION
**Repository:** https://github.com/bonaventuresimeon/001-build-your-first-aws-cloud-environment

## Objective
Build a reproducible AWS network foundation with infrastructure as code, secure access controls, explicit cost gates, validation, deployment, operations, and teardown documentation.

## Scope
- Dedicated VPC with DNS support.
- Public subnet and isolated private subnet.
- Internet Gateway and public route table.
- Private S3 gateway endpoint.
- Security group with no inbound rules.
- Optional Amazon Linux 2023 EC2 demonstration, disabled by default and managed through Systems Manager rather than SSH.

This is a single-AZ learning baseline, not a production high-availability architecture. A NAT Gateway is intentionally excluded to avoid recurring cost.

## Quick start
Requirements: Windows PowerShell, Node.js 20+, Git, and AWS CLI v2 for cloud operations.

```powershell
node scripts/validate-template.mjs
node --test tests/validate-template.test.mjs
```

## Deployment safety
The template does not create EC2 by default. Deployment is dry-run unless `-Execute` is explicitly supplied. A real deployment also requires `-AcknowledgePotentialCharges`; enabling EC2 requires `-DeployDemoInstance`.

CloudFormation itself has no service charge, but resources created by a stack may be billable. Budget notifications are alerts, not hard spending caps. Check current regional pricing before deployment.

## Security
- Never commit credentials, private keys, tokens, or account-specific secrets.
- Prefer temporary credentials and MFA; apply least privilege.
- No inbound SSH rule is created.
- Optional EC2 requires IMDSv2.

## Progress
- [x] Repository inspected and implementation plan established.
- [x] Initial architecture and safety controls authored.
- [x] Local structural validation and automated tests executed (5/5 tests passing).
- [x] PowerShell syntax and deployment/teardown safety guards checked.
- [x] GitHub Actions validation workflow added.
- [ ] AWS service-side validation.
- [ ] Approved live deployment and resource verification.
- [ ] Cleanup and independent reproduction.
- [ ] Final QA sign-off.

See `docs/acceptance-criteria.md` and `docs/qa-report.md`. This project will not be marked COMPLETE until the required evidence exists.
