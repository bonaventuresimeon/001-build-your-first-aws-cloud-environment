# Cost and cleanup controls

## Resource scope

The CloudFormation template always provisions the 17-resource network foundation: a VPC, four subnets, route tables and associations, an Internet Gateway, one S3 Gateway VPC Endpoint, and a deny-all baseline security group. It does not create compute by default. When explicitly selected during planning, it can add four conditional resources: one EC2 web server, its web security group, IAM role, and instance profile.

The design intentionally avoids common hourly-billed network and compute services. This does not guarantee that the AWS account has zero cost.

## Cost exposure to review

- AWS documents no additional charge for VPC use itself and no additional endpoint charge for S3 Gateway VPC Endpoints.
- If the optional web server is enabled, EC2 compute, EBS storage, internet data transfer, and its public IPv4 address can incur charges. AWS currently lists an in-use public IPv4 address at US$0.005/hour (US$3.60 across 720 hours), before EC2/EBS/data-transfer costs. Re-check the published rates before deployment.
- The optional EC2 server is disabled by default. Its instance type defaults to t3.micro; actual EC2 pricing depends on the Region, operating system, tenancy, and usage.
- AWS Budgets and billing alerts are notification mechanisms, not hard spending caps.
- Prices, free-tier eligibility, taxes, and service terms can change. Review the official [AWS VPC pricing](https://aws.amazon.com/vpc/pricing/) and [Amazon EC2 on-demand pricing](https://aws.amazon.com/ec2/pricing/on-demand/) before every live release.

## Pre-deployment checklist

- [ ] Confirm the expected AWS account ID and Region.
- [ ] Confirm at least two standard Availability Zones are available in that account and Region.
- [ ] Review the complete CloudFormation change set.
- [ ] Confirm whether the change set is network-only or includes the optional web server.
- [ ] If optional EC2 is enabled, confirm exactly one server plus its IAM role, instance profile, and web security group are present.
- [ ] Review current EC2, EBS, public IPv4, and data-transfer pricing and confirm spending approval.
- [ ] Confirm no NAT, database, load balancer, Elastic IP allocation, or paid interface endpoint is included.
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
8. Inspect resources tagged with ReleaseId=aws-network-foundation-001 through the targeted AWS service queries and Resource Groups Tagging API, including the optional EC2 instance, web security group, IAM role and EBS volume if they were created.
9. Remove any non-stack resource only after independently verifying ownership and obtaining separate approval.
10. Review Cost Explorer and billing data after AWS reporting has had time to update.

Do not delete unrelated resources. Never assume a successful delete-stack response means every resource is gone.

## What the cleanup audit does not prove

The audit checks one stack, the selected AWS Region, resource types covered by its API queries, and resources discoverable through the configured release tag. It cannot guarantee that the entire AWS account has zero billing or detect every untagged resource in every AWS service. The billing console must still be reviewed after its reporting delay.
