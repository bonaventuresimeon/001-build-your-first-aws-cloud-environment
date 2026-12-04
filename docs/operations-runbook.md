# Operations runbook

## Release identifiers

- CloudFormation stack prefix: `aws-network-foundation-001-`
- Portfolio tag: `PortfolioId=001`
- Management tag: `ManagedBy=CloudFormation`
- Environment tag: `Environment=foundation`

## Preflight

1. Use Ubuntu/Linux with AWS CLI v2 and Python 3.
2. Authenticate with a short-lived federated identity.
3. Confirm the intended AWS account and Region.
4. Run local JSON, Bash, structural, and safety tests.
5. Create a non-executed CloudFormation change set.
6. Retrieve its exact ARN and review resource actions, replacements, account, and Region.
7. Obtain explicit release approval for that exact change set.
8. Execute only by passing the reviewed ARN to the guarded deployment script.

## Deployment

Use the guarded command in the README. The deployment script verifies the account ID, checks that at least two Availability Zones are available, validates the CloudFormation template with AWS, and creates a non-executed change set. The execution path verifies the supplied change-set ARN against the selected stack, account, and Region before executing that exact change set.

Do not deploy if the change set includes resources outside the approved network foundation.

## Post-deployment verification

- Confirm CloudFormation stack status is CREATE_COMPLETE or UPDATE_COMPLETE.
- Confirm four subnets across two distinct Availability Zones.
- Confirm public route table associations and Internet Gateway route.
- Confirm private route tables have no general internet default route.
- Confirm S3 gateway endpoint is associated with both private route tables.
- Confirm baseline workload security group has no ingress or egress rules.
- Confirm no compute, NAT Gateway, database, load balancer, Elastic IP, or paid interface endpoint was created.
- Save redacted command output and screenshots.

## Failure handling

If CloudFormation reports a failed create or update:
1. Stop additional changes.
2. Capture the stack events and failure reason.
3. Identify whether the stack is in a rollback or rollback-failed state.
4. Do not manually delete resources while CloudFormation is still operating.
5. Correct the template or account prerequisite in a reviewed change.
6. Retry only after understanding the failure and confirming the resource inventory.

## Rollback and teardown

For a temporary validation environment, use the guarded deletion script after explicit approval. Wait for stack deletion, then verify the stack is absent and inspect residual resources.

For an enduring production foundation, do not run teardown as routine cleanup. Use the organization's change-management, dependency, backup, and outage approval process. Never remove a VPC that contains active production dependencies.

## Operational ownership

This repository provides infrastructure code and release controls. It does not replace an organization's on-call process, incident response plan, change approval, or service-level objectives.
