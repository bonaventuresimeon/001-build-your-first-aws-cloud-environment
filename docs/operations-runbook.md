# Operations runbook

This runbook is for an operator responsible for approving and operating Project 001: Build Your First AWS Environment. The default deployment creates a 17-resource network-only foundation. A separate optional plan can add a four-resource Amazon Linux web-server workload. Read docs/implementation-guide.md before executing any command; it explains the purpose, inputs, outputs, side effects and verification behavior of each script.

## Release identifiers

- CloudFormation stack prefix: aws-network-foundation-001-
- Portfolio tag: PortfolioId=001
- Sequence tag: PortfolioSequence=001
- Release tag: ReleaseId=aws-network-foundation-001
- Management tag: ManagedBy=CloudFormation
- Environment tag: Environment=foundation

## 1. Local preflight

Use Ubuntu/Linux with Bash 4+, Git, Python 3, Node.js 24, and AWS CLI v2.

Run the local checks from the README. They parse the source, inspect template structure, and use mocked AWS CLI responses. They must not be described as live AWS validation.

## 2. Authenticate and identify the account

Use IAM Identity Center or another approved short-lived federated identity. Confirm the exact Region and 12-digit AWS account ID.

The deployment script calls STS to read the authenticated account and compares it with the expected value entered by the operator. The script does not print or store credentials.

## 3. Create a review-only change set

Run scripts/deploy.sh with --plan. This calls AWS to confirm account identity, discover two available standard Availability Zones, validate the template, and create a CloudFormation change set without executing it.

To keep the plan network-only, omit `--with-web-server`. To include the optional EC2 demonstration workload, add `--with-web-server` to the planning command only. The flag is rejected outside planning mode. The resulting plan is still not executed.

Planning may leave a REVIEW_IN_PROGRESS placeholder stack. No VPC, subnet, EC2, or EBS resources are created during this stage.

Review the full change-set details:
- Stack name, account ID and Region.
- AvailabilityZoneA and AvailabilityZoneB parameters.
- Whether the plan contains exactly the 17-resource network foundation or that foundation plus all four optional resources.
- If enabled, confirm `EnableWebServer=true`, the allowed instance type, the EC2 role, instance profile, dedicated web security group, and instance.
- Confirm inbound HTTP TCP 80 only, outbound HTTPS TCP 443 only, no SSH ingress, IMDSv2 requirement, and encrypted root-volume settings.
- Review current EC2, EBS, public IPv4, and data-transfer charges for the selected Region.
- Whether each action is Add.
- Release ownership tags.
- No NAT, database, load balancer, Elastic IP allocation, or paid interface endpoint.
- No unexpected deletion or replacement action.

Obtain explicit approval for the exact ARN and the full cost scope.

## 4. Execute the approved change set

Run scripts/deploy.sh with --execute, the expected account, the exact change-set ARN, matching confirmation ARN, and --acknowledge-potential-charges.

The script queries AWS again, rejects any non-CREATE change set, validates that the resource list is exactly the 17-resource network foundation or that foundation plus all four optional web resources, checks that `EnableWebServer` matches the actual resource set, validates tags, asks the operator to type the full ARN, and then executes that change set. It waits for CloudFormation to report CREATE_COMPLETE.

Do not execute a different ARN from the one reviewed.

## 5. Verify the deployed network

Run scripts/verify-deployment.sh with the exact stack name, Region and expected account ID.

The verifier uses read-only APIs to confirm:
- The stack and all 17 base resources reached CREATE_COMPLETE. If the optional server was enabled, its four additional resources must also reach CREATE_COMPLETE.
- The four subnets are in the expected VPC and use the planned CIDRs.
- The two public-routing subnets and two private subnets occupy two distinct AZs.
- Public subnets use the public route table.
- Each private subnet uses its dedicated route table.
- Only the public route table has a general internet default route.
- The IGW is attached to the VPC.
- The S3 Gateway Endpoint is available and associated with both private route tables.
- The baseline workload security group has no ingress and no egress rules.
- If the optional web server exists, the verifier confirms it is running in public subnet A, has its expected HTTP page responding, is Online in Systems Manager, has no SSH ingress, uses the approved HTTP/HTTPS-only security group, requires IMDSv2, and has one encrypted 8 GiB gp3 root volume.

The optional HTTP page is a learning demonstration, not a production application or a TLS-protected service. Do not submit credentials or sensitive data to it.

Save the command output and actual AWS console screenshots. Redact account IDs, resource IDs, IP addresses and other sensitive information before publishing evidence.

## 6. Cancel a plan that will not be executed

If the plan is abandoned, run scripts/cancel-change-set.sh first without --execute. Review the target stack and exact ARN.

With explicit approval, run it with --execute and the same full ARN in --confirm-change-set-arn. The script only removes an unexecuted CREATE change set and an empty REVIEW_IN_PROGRESS placeholder stack with the release ownership tags. It refuses a stack with resource records.

## 7. Temporary teardown

For a temporary environment, use scripts/destroy.sh after explicit deletion approval. The script verifies the account, all three ownership tags, exact stack name and interactive confirmation.

It then requests CloudFormation deletion, waits for completion, and invokes scripts/audit-cleanup.sh. The audit checks CloudFormation resource history, explicit network/compute/storage inventories, and release-tagged resources, including the optional EC2 instance, web security group, and EBS root volume if they were created.

Investigate every remaining resource. Never delete a resource based only on a similar name or tag if its ownership is uncertain.

For an enduring network that supports active applications, do not use this temporary teardown procedure. Follow the organization's change-management, dependency, backup and outage-approval process.

## 8. Failure handling

If a CloudFormation operation fails:

1. Stop new deployment and deletion attempts.
2. Inspect CloudFormation stack events and the failing logical resource.
3. Determine whether CloudFormation is still creating, rolling back, or has reached a failed terminal state.
4. Do not manually remove dependencies while CloudFormation is still operating.
5. Record the actual error and investigate permissions, CIDR conflicts, AZ selection, service quotas, or resource-specific validation.
6. Correct the source in a reviewed change and create a new change set.
7. Never repeatedly redeploy without understanding the previous failure.

## 9. Release ownership

This repository provides infrastructure code, checks and operating procedures. It does not replace an organization's change approval, incident response, on-call coverage, service-level objectives or production support process.
