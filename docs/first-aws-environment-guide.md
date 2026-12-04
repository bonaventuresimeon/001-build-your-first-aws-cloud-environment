# 001: Build Your First AWS Environment

This guide explains the first AWS environment in beginner-friendly language. It connects account preparation, security, cost awareness, network design, infrastructure as code, validation, and cleanup into one understandable path.

## What you are building

You are building the secure foundation of your first AWS environment. The current implementation uses AWS CloudFormation to define a dedicated Amazon Virtual Private Cloud (VPC) across two Availability Zones.

The network foundation contains 17 resources:

- One VPC with the address range `10.20.0.0/16`.
- Two public-routing subnets and two private subnets, spread across two distinct Availability Zones.
- An Internet Gateway and a route table for the public-routing subnets.
- Separate route tables for the private subnets.
- An Amazon S3 Gateway VPC Endpoint attached to both private route tables.
- A workload security group that starts with no inbound or outbound rules.

**Important scope boundary:** this first environment is the secure network and infrastructure foundation. It does not launch an EC2 server, database, container, load balancer, or application. That is deliberate: the first build teaches account safety, networking, and controlled infrastructure deployment without leaving compute running or creating a public IP address by default. The result is a foundation to which a later, separately reviewed workload can be attached.

## Learning outcomes

After completing this project, a beginner should be able to:

1. Explain what an AWS account and Region are.
2. Protect the account's root user and use a separate administrative identity.
3. Explain why least privilege and temporary credentials are safer than shared long-lived access keys.
4. Explain the difference between a VPC, subnet, Availability Zone, route table, Internet Gateway, endpoint, and security group.
5. Read a simple network diagram and follow the path of network traffic.
6. Explain what infrastructure as code means and why CloudFormation makes the environment repeatable.
7. Distinguish local validation, an AWS plan/change set, an executed deployment, live verification, and cleanup.
8. Review potential AWS charges and check that temporary resources have been removed.

## Stage 1 — Prepare the AWS account safely

Use the official [Getting Started with AWS](https://docs.aws.amazon.com/getting-started/) guide to understand account creation and environment setup.

Before creating resources:

- Confirm that you control the account's root email address and recovery contact details.
- Enable multi-factor authentication (MFA) for the root user.
- Do not use the root user for day-to-day work.
- Create or use a separate administrator through AWS IAM Identity Center, and use temporary sign-in sessions where possible.
- Give each identity only the permissions it needs. Do not share credentials or commit access keys, passwords, MFA codes, or tokens to GitHub.

AWS's [account-administrator security guidance](https://docs.aws.amazon.com/signin/latest/userguide/best-practices-admin.html) describes root MFA, a separate administrative identity, least-privilege access, and temporary workload credentials. Review the [IAM best practices](https://aws.amazon.com/iam/resources/best-practices/) as well.

This repository does not create or change your AWS account identities. Account setup is a prerequisite that must be completed and checked by the account owner.

## Stage 2 — Put cost visibility in place before deployment

Open AWS Billing and Cost Management and create a cost budget with email notifications. AWS's [Create a cost budget](https://docs.aws.amazon.com/cost-management/latest/userguide/create-cost-budget.html) procedure supports actual-cost and forecasted-cost alert thresholds.

A budget is an alerting and monitoring control, not a hard spending cap. It does not automatically prevent every charge. Check the current prices and Free Tier or Free Plan eligibility for your account and Region before starting any live AWS work.

Cost design in this project is intentionally conservative:

- A VPC itself has no additional usage charge under the published VPC pricing guidance.
- S3 Gateway VPC Endpoints have no additional endpoint charge.
- The template does not create EC2, NAT Gateway, RDS, load balancers, Elastic IP addresses, or paid interface endpoints.
- No public IPv4 address is allocated by this template.
- Other AWS services, data transfer, resources already in the account, and later workloads can still incur charges.

Read [Amazon VPC pricing](https://aws.amazon.com/vpc/pricing/), the [VPC pricing explanation](https://docs.aws.amazon.com/vpc/latest/userguide/what-is-amazon-vpc.html), and the [Gateway Endpoint pricing notes](https://docs.aws.amazon.com/vpc/latest/privatelink/gateway-endpoints.html). Recheck prices when you deploy; never treat a historical tutorial price as a quote.

## Stage 3 — Understand the AWS network

An AWS Region is a geographic area. An Availability Zone (AZ) is an isolated location group within a Region. This project uses two distinct AZs so that the network is not concentrated in one zone.

The VPC is the private network boundary. Subnets divide its address range into smaller sections. Route tables decide where subnet traffic goes. An Internet Gateway provides a route target for public internet traffic. A Gateway VPC Endpoint provides a private route to supported AWS services such as S3. A security group controls allowed traffic for resources that use it.

The address plan is:

| Network part | Address range | Purpose |
|---|---|---|
| VPC | `10.20.0.0/16` | Overall private network |
| Public-routing subnet A | `10.20.1.0/24` | Public route table in AZ A |
| Public-routing subnet B | `10.20.2.0/24` | Public route table in AZ B |
| Private subnet A | `10.20.101.0/24` | Isolated subnet in AZ A |
| Private subnet B | `10.20.102.0/24` | Isolated subnet in AZ B |

The word *public* in “public-routing subnet” refers to its route table having a route to the Internet Gateway. It does not mean that a server has been launched there or that a server is automatically exposed to the internet. The template disables automatic public IPv4 assignment and creates no servers.

For the official preparation sequence, see [Plan your VPC](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-getting-started.html). It covers account access, permissions, address ranges, Availability Zone selection, connectivity, and VPC creation.

## Stage 4 — Understand the infrastructure code

AWS CloudFormation lets you describe AWS resources in a template and manage the resulting collection as a stack. A stack groups related resources so they can be created, updated, and deleted together.

Read [Creating your first CloudFormation stack](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/gettingstarted.walkthrough.html) for the console-based introduction, then review [Working with CloudFormation templates](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/template-guide.html).

In this repository:

- `infra/network-baseline.json` is the desired network design.
- `scripts/validate-template.mjs` checks important architecture rules without accessing AWS.
- `tests/validate-template.test.mjs` tests those rules.
- `tests/test-safety-guards.sh` and `tests/test-cancel-change-set.sh` use a fake AWS CLI to exercise safety logic without contacting AWS.
- `scripts/deploy.sh` separates local-only checks, planning, and execution.
- `scripts/verify-deployment.sh` checks the actual deployed network using read-only AWS queries.
- `scripts/destroy.sh` and `scripts/audit-cleanup.sh` support a separately authorized temporary-environment teardown and residual-resource review.

## Stage 5 — Validate before AWS changes

Clone the GitHub repository and run the local checks described in the [README](../README.md) and [setup guide](setup.md). Local validation does not require AWS credentials and does not create AWS resources.

A passing local test is evidence about the code and test conditions only. It does not prove that AWS accepted the template, that an AWS environment was deployed, or that cleanup succeeded.

## Stage 6 — Plan, review, and deploy deliberately

Use the default deployment-script mode first. It performs local-only validation.

The `--plan` mode authenticates to the selected AWS account, validates the template through AWS, and creates a non-executed CloudFormation change set. A change set is a proposal: it lets the operator inspect intended resource changes before applying them. It is not the completed deployment.

Only a separately authorized `--execute` operation applies the exact reviewed change set. The script checks the account, Region, release ownership tags, resource actions, and explicit confirmation. Read [CloudFormation change-set guidance](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/using-cfn-updating-stacks-changesets.html) before approving any execution.

**Do not run live deployment commands merely to make a tutorial appear complete.** Confirm account access, cost alerts, available budget, and explicit authorization first.

## Stage 7 — Verify and clean up

After an approved deployment, use the read-only verifier to compare the live VPC, subnets, route tables, endpoint, security group, Availability Zones, and stack state with the design.

If the environment was created only for learning and is no longer needed, use the documented teardown procedure after obtaining deletion approval. Then run the residual-resource audit and review AWS billing after usage data has updated. A successful CloudFormation deletion message alone is not proof that every related resource or charge has disappeared.

## Beginner glossary

| Term | Plain-language meaning |
|---|---|
| AWS account | The account boundary that owns your AWS resources and billing. |
| Region | A geographic AWS location that contains multiple Availability Zones. |
| Availability Zone | An isolated location group inside a Region. |
| VPC | Your logically isolated network space inside AWS. |
| Subnet | A smaller IP address range inside a VPC. |
| CIDR | A written way to describe an IP address range, such as `10.20.0.0/16`. |
| Route table | A set of directions that tells network traffic where to go. |
| Internet Gateway | A VPC component used as a route target for internet connectivity. |
| Security group | A stateful network traffic filter attached to supported resources. |
| Gateway VPC Endpoint | A route-table target for private access to supported services such as S3. |
| CloudFormation template | A file describing the AWS resources and configuration you want. |
| CloudFormation stack | The managed group of resources created from a template. |
| Change set | A preview of proposed stack changes before they are executed. |

## Official learning resources

1. [Getting Started with AWS](https://docs.aws.amazon.com/getting-started/)
2. [AWS account-administrator security best practices](https://docs.aws.amazon.com/signin/latest/userguide/best-practices-admin.html)
3. [IAM best practices](https://aws.amazon.com/iam/resources/best-practices/)
4. [Create a cost budget](https://docs.aws.amazon.com/cost-management/latest/userguide/create-cost-budget.html)
5. [Plan your VPC](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-getting-started.html)
6. [Creating your first CloudFormation stack](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/gettingstarted.walkthrough.html)
7. [CloudFormation template guide](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/template-guide.html)
8. [CloudFormation change sets](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/using-cfn-updating-stacks-changesets.html)
9. [VPC gateway endpoints](https://docs.aws.amazon.com/vpc/latest/privatelink/gateway-endpoints.html)
10. [Amazon VPC pricing](https://aws.amazon.com/vpc/pricing/)

These references explain AWS product behavior. They do not certify that this repository's code has passed CI, that an AWS deployment has occurred, or that cleanup has been completed.
