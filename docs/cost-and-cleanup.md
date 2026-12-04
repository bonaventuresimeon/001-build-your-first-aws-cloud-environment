# Cost and cleanup controls

## Resource scope

The CloudFormation template provisions a VPC, subnets, route tables, route associations, an Internet Gateway, a gateway-type S3 VPC endpoint, and a security group. It does not provision compute, databases, NAT Gateways, load balancers, Elastic IP addresses, or interface endpoints.

The design intentionally avoids common hourly-billed network and compute services. This does not guarantee that the AWS account has zero cost.

## Cost exposure to review

- VPC network primitives and gateway endpoints generally do not have the same hourly endpoint charge as interface endpoints; confirm current AWS pricing for the selected Region.
- Data transfer, public IPv4 addresses allocated by other resources, CloudFormation activity beyond free allowances, logging, monitoring, and unrelated account resources may incur charges.
- The stack itself does not allocate public IPv4 addresses or create data-processing workloads.
- AWS Budgets and billing alerts are notification mechanisms, not hard spending caps.
- Prices, free-tier eligibility, taxes, and service terms can change. Review the official AWS pricing pages before every live release.

## Pre-deployment checklist

- [ ] Confirm AWS account ID and Region.
- [ ] Confirm at least two Availability Zones are available.
- [ ] Review the CloudFormation change set.
- [ ] Confirm no compute, NAT, database, load balancer, Elastic IP, or paid interface endpoint is included.
- [ ] Review current service pricing and data-transfer implications.
- [ ] Obtain explicit authorization to execute the change set.

## Cleanup procedure

1. Record stack name, account ID, and Region.
2. Identify resources owned by the stack using CloudFormation stack resources.
3. Check for resources created manually or by other stacks that reference the VPC.
4. Obtain explicit deletion authorization.
5. Execute the guarded teardown script.
6. Wait for CloudFormation stack deletion to complete.
7. Query CloudFormation for the stack and verify it is absent.
8. Inspect VPCs, subnets, route tables, Internet Gateways, VPC endpoints, security groups, and Elastic IP allocations for resources tagged to this release.
9. Remove unused non-stack resources only after verifying ownership and obtaining approval.
10. Review Cost Explorer and billing data after AWS reporting has had time to update.

Do not delete unrelated resources. Stack deletion is not evidence that all account-level charges have stopped.

## Change-set cleanup

If a plan was created but not deployed, inspect and delete the unused change set. An unused change set is not an active network deployment, but stale change sets should be removed to keep the release record clear.
