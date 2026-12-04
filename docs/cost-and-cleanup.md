# Cost and cleanup controls

## Resource scope

The CloudFormation template provisions a VPC, four subnets, route tables, route associations, an Internet Gateway, one S3 Gateway VPC Endpoint, and a deny-all security group. It does not provision compute, databases, NAT Gateways, load balancers, Elastic IP addresses, or paid interface endpoints.

The design intentionally avoids common hourly-billed network and compute services. This does not guarantee that the AWS account has zero cost.

## Cost exposure to review

- AWS documents no additional charge for VPC use itself and no additional charge for S3 Gateway VPC Endpoints. Confirm current AWS pricing for the selected Region before deployment.
- Data transfer, public IPv4 addresses allocated by other resources, logging, monitoring, snapshots, and unrelated account resources may incur charges.
- The stack does not allocate public IPv4 addresses or create data-processing workloads.
- AWS Budgets and billing alerts are notification mechanisms, not hard spending caps.
- Prices, free-tier eligibility, taxes, and service terms can change. Review the official [AWS VPC pricing page](https://aws.amazon.com/vpc/pricing/) and any other relevant service pricing before every live release.

## Pre-deployment checklist

- [ ] Confirm the expected AWS account ID and Region.
- [ ] Confirm at least two standard Availability Zones are available in that account and Region.
- [ ] Review the complete CloudFormation change set.
- [ ] Confirm no compute, NAT, database, load balancer, Elastic IP, or paid interface endpoint is included.
- [ ] Review current service pricing and data-transfer implications.
- [ ] Obtain explicit authorization to execute the exact change-set ARN.

## Abandoned plan cleanup

The first plan for a new stack can leave a CloudFormation REVIEW_IN_PROGRESS placeholder. It has no VPC resources, but should not be left behind when the plan is abandoned.

Use scripts/cancel-change-set.sh in its default mode to inspect the target. It is read-only. With explicit execution and exact ARN confirmation, the script verifies that the stack is an empty, unexecuted CREATE placeholder, deletes the change set, then deletes the placeholder stack. It refuses deployed stacks and stacks with resource records.

## Deployed stack cleanup

For a temporary deployment:

1. Record the exact stack name, account ID, Region, and release identifier.
2. Obtain explicit authorization to delete the stack.
3. Run scripts/destroy.sh in its default mode and inspect the target.
4. If approved, run it with the expected account ID, --execute, and exact --confirm-stack-name. Type the exact stack name at the interactive prompt.
5. Wait for CloudFormation stack deletion to complete.
6. Run the automated scripts/audit-cleanup.sh check.
7. Review CloudFormation resource history for DELETE_COMPLETE and investigate DELETE_SKIPPED or failed resources.
8. Inspect resources tagged with ReleaseId=aws-network-foundation-001 through the targeted AWS service queries and Resource Groups Tagging API.
9. Remove any non-stack resource only after independently verifying ownership and obtaining separate approval.
10. Review Cost Explorer and billing data after AWS reporting has had time to update.

Do not delete unrelated resources. Never assume a successful delete-stack response means every resource is gone.

## What the cleanup audit does not prove

The audit checks one stack, the selected AWS Region, resource types covered by its API queries, and resources discoverable through the configured release tag. It cannot guarantee that the entire AWS account has zero billing or detect every untagged resource in every AWS service. The billing console must still be reviewed after its reporting delay.
