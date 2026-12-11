# 001: Build Your First AWS Environment

This guide explains the first AWS environment in beginner-friendly language. It connects account preparation, security, cost awareness, network design, infrastructure as code, validation, and cleanup into one understandable path.

## What you are building

You are building your first AWS environment with AWS CloudFormation. Its base layer defines a dedicated Amazon Virtual Private Cloud (VPC) across two Availability Zones.

The always-on network foundation contains 17 resources:

- One VPC with the address range `10.20.0.0/16`.
- Two public-routing subnets and two private subnets, spread across two distinct Availability Zones.
- An Internet Gateway and a route table for the public-routing subnets.
- Separate route tables for the private subnets.
- An Amazon S3 Gateway VPC Endpoint attached to both private route tables.
- A workload security group that starts with no inbound or outbound rules.

**Default and optional scope:** the default build creates only the 17-resource network foundation. An optional Amazon Linux 2023 EC2 web server can be included by explicitly adding `--with-web-server` to the planning command. That adds four conditional resources: an EC2 instance, web security group, IAM role, and instance profile. It is disabled by default to avoid surprise compute and public IPv4 charges. The optional server exposes a simple public HTTP page on port 80, prohibits inbound SSH, uses Systems Manager Session Manager for administration, requires IMDSv2, and has an encrypted 8 GiB gp3 root volume. It is a learning server, not a production application.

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
- The default network-only deployment does not create EC2 or allocate a public IPv4 address.
- The optional web-server deployment creates one EC2 instance, one public IPv4 address, and a root EBS volume. AWS's published VPC price lists public IPv4 at US$0.005 per hour (US$3.60 for 720 hours), before EC2, EBS, and data-transfer charges.
- The template never creates a NAT Gateway, RDS database, load balancer, Elastic IP allocation, or paid interface endpoint.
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

The word *public* in “public-routing subnet” refers to its route table having a route to the Internet Gateway. It does not mean that a server is automatically launched there. The base template disables automatic public IPv4 assignment. When the optional server is enabled, CloudFormation explicitly associates a public IPv4 address with that one EC2 network interface so the learner can open the demonstration page.

For the official preparation sequence, see [Plan your VPC](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-getting-started.html). It covers account access, permissions, address ranges, Availability Zone selection, connectivity, and VPC creation.

## Stage 4 — Understand the infrastructure code

AWS CloudFormation lets you describe AWS resources in a template and manage the resulting collection as a stack. A stack groups related resources so they can be created, updated, and deleted together.

Read [Creating your first CloudFormation stack](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/gettingstarted.walkthrough.html) for the console-based introduction, then review [Working with CloudFormation templates](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/template-guide.html).

In this repository:

- `infra/network-baseline.json` is the desired network and optional web-server design.
- `scripts/validate-template.mjs` checks important architecture rules without accessing AWS, including the optional server's SSM role, IMDSv2, HTTP/HTTPS rule limits, and encrypted root volume.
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

To plan the default network-only build, use `--plan`. To include the optional EC2 server, add `--with-web-server` to that planning command:

```bash
bash scripts/deploy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --expected-account-id YOUR_12_DIGIT_AWS_ACCOUNT_ID \
  --plan \
  --with-web-server
```

The option is intentionally accepted only during planning. Inspect the exact change set and confirm that all four optional resources are present, that `EnableWebServer=true`, that the instance type is expected, and that the EC2, EBS, and public IPv4 costs are acceptable. Do not execute a web-server change set merely to complete the tutorial.

Only a separately authorized `--execute` operation applies the exact reviewed change set. The script checks the account, Region, release ownership tags, resource actions, exact optional resource set, and explicit typed ARN confirmation. Read [CloudFormation change-set guidance](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/using-cfn-updating-stacks-changesets.html) before approving any execution.

**Do not run live deployment commands merely to make a tutorial appear complete.** Confirm account access, cost alerts, available budget, and explicit authorization first.

## Stage 7 — Verify and clean up

After an approved deployment, use the read-only verifier to compare the live VPC, subnets, route tables, endpoint, security group, Availability Zones, and stack state with the design. If the optional EC2 server was enabled, it also checks instance state, HTTP page response, SSM Online status, security-group rules, IMDSv2, and encrypted root volume.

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
| EC2 instance | A virtual computer rented from AWS for a workload. |
| Systems Manager Session Manager | An AWS-managed way to open a shell on an EC2 instance without allowing inbound SSH. |
| IMDSv2 | The token-based version of the EC2 Instance Metadata Service. |
| Public IPv4 address | An internet-routable IP address; AWS charges an hourly fee for dedicated public IPv4 addresses. |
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

11. [Amazon Linux 2023 AMIs with SSM Agent preinstalled](https://docs.aws.amazon.com/systems-manager/latest/userguide/ami-preinstalled-agent.html)
12. [Systems Manager Session Manager prerequisites](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-prerequisites.html)
13. [Connect to EC2 using Session Manager](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/connect-with-systems-manager-session-manager.html)
14. [AWS VPC public IPv4 pricing](https://aws.amazon.com/vpc/pricing/)
15. [AWS EC2 on-demand pricing](https://aws.amazon.com/ec2/pricing/on-demand/)

These references explain AWS product behavior. They do not certify that this repository's code has passed CI, that an AWS deployment has occurred, or that cleanup has been completed.
