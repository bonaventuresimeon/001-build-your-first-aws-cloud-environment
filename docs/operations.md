# Operations and troubleshooting

This guide describes the operational sequence for Project 001: Build Your First AWS Environment. It uses Linux Bash commands and the guarded scripts in the current release. The default deployment contains the two-AZ network foundation only; a small EC2 web server is an explicit optional workload.

## Release sequence

1. Run local validation and the mocked safety tests.
2. Authenticate to the intended AWS account through IAM Identity Center or another short-lived federated role.
3. Confirm the account ID and Region independently.
4. Run the deployment script in `--plan` mode. AWS validates the template and creates a change set, but the proposed infrastructure is not executed.
5. Inspect the entire change set, including every resource action, property change, account, Region, tag, and Availability Zone value.
6. If opting into the web server, verify that the plan adds exactly the four optional resources (EC2 instance, web security group, IAM role, and instance profile), sets `EnableWebServer=true`, uses the expected instance type, prohibits inbound SSH, and permits only HTTP 80 inbound/HTTPS 443 outbound.
7. Review EC2, EBS, public IPv4, and data-transfer pricing for the selected Region. Approve that exact change-set ARN and its possible charges.
8. Run the guarded `--execute` path and type the full ARN when prompted.
9. Run the read-only live verifier to confirm actual VPC resources and, when enabled, the EC2/HTTP/SSM controls.
10. Record real terminal output and screenshots with sensitive information redacted.

The full reason for each flag and command is documented in the [implementation guide](implementation-guide.md). Do not copy a command without understanding whether it contacts AWS or changes resources.

## Why the deployment process has two stages

The first stage uses `aws cloudformation deploy --no-execute-changeset`. AWS creates a change set and exits without executing it. A change set is a preview of what CloudFormation intends to create or change; it can be reviewed before its resource operations are applied. [AWS change-set guidance](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/using-cfn-updating-stacks-changesets.html).

The second stage describes the exact ARN, checks the expected stack and account, verifies the resource list and ownership tags, then asks the operator to type that complete ARN again. Only after those checks does it call `execute-change-set`.

## Planning the optional web server

The default command plans only the 17-resource VPC foundation. To include the optional web server, add the flag only to the planning command:

```bash
bash scripts/deploy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --expected-account-id YOUR_12_DIGIT_AWS_ACCOUNT_ID \
  --plan \
  --with-web-server
```

The option is not accepted outside `--plan`. It adds a conditional instance, security group, IAM role, and instance profile. It does not execute them. Only after reviewing the full change set and cost should the operator use the normal separate `--execute` command.

## Post-deployment acceptance

Run:

```bash
bash scripts/verify-deployment.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --expected-account-id YOUR_12_DIGIT_AWS_ACCOUNT_ID
```

The verifier calls read-only AWS APIs and checks:
- The stack is `CREATE_COMPLETE` and has the expected ownership tags.
- All 17 expected resources exist and are in `CREATE_COMPLETE`.
- The four subnets have the intended CIDRs, share the VPC, and occupy two distinct Availability Zones.
- Public subnets use the public route table and private subnets use separate route tables.
- Only the public route table has the general IPv4 default route to the Internet Gateway.
- The S3 Gateway Endpoint is available and attached to both private route tables.
- The workload security group has no ingress or egress permissions.
- By default, no EC2 instance is created. If the optional web server was approved, exactly one instance exists and no NAT Gateway, database, load balancer, Elastic IP allocation, or paid interface endpoint was created.
- If the web server is enabled, it is running in public subnet A, reachable over HTTP 80, Online in Systems Manager, requires IMDSv2, has no inbound SSH rule, and uses the approved encrypted EBS root volume.

The script does not change the stack. It prints resource identifiers and Availability Zone names; redact them before publishing evidence.

## Cancelling an abandoned plan

If a change set is not going to be executed, do not leave an unused plan placeholder behind. The cancellation command only accepts an unexecuted CREATE change set associated with an empty `REVIEW_IN_PROGRESS` stack. It confirms account, Region, exact ARN and release tags, and refuses to continue if resource records exist.

The cancellation process deletes the change set first and the empty placeholder stack second. See [cancel-change-set.sh](../scripts/cancel-change-set.sh) and [test-cancel-change-set.sh](../tests/test-cancel-change-set.sh).

## Failure handling

If CloudFormation reports a failed operation:

1. Stop additional deployment or deletion attempts.
2. Retrieve recent stack events and record the failing logical resource and reason.
3. Determine whether CloudFormation is creating, rolling back, or has reached a failed terminal state.
4. Do not manually remove dependent resources while CloudFormation is operating.
5. Correct the template, account prerequisite, or permission in a reviewed change.
6. Create and inspect a fresh change set. A previous change set may no longer be valid after the stack changes.

Useful read-only command:

```bash
aws cloudformation describe-stack-events \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --max-items 40
```

The command asks CloudFormation for the stack's recent event history. It does not alter resources.

## Temporary teardown

Only for a temporary environment, request explicit deletion authorization and run the guarded command:

```bash
bash scripts/destroy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --expected-account-id YOUR_12_DIGIT_AWS_ACCOUNT_ID \
  --execute \
  --confirm-stack-name aws-network-foundation-001-prod
```

The script checks the account and release tags, then asks the operator to type the exact stack name. It waits for CloudFormation and runs the residual-resource audit. A deletion is not accepted until the audit passes and the AWS Billing console has been reviewed after its reporting delay.

For an enduring network with active application dependencies, do not run teardown as routine cleanup. Follow the organization's change-management, backup, dependency, and outage-approval process. Never remove a VPC that contains active production services.

## Operational ownership

This repository provides reusable infrastructure code, validation, and runbooks. It does not replace an organization's change approval, on-call process, incident response plan, security operations, service-level objectives, or production support model.
