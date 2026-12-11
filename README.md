# 001: Build Your First AWS Environment

**Track:** Cloud Engineering  
**Delivery status:** SOURCE IMPLEMENTED — LIVE AWS VALIDATION PENDING  
**Repository:** https://github.com/bonaventuresimeon/001-build-your-first-aws-cloud-environment

## Purpose

This project builds a secure first AWS environment and teaches a beginner how to prepare an AWS account, control access and spending, provision a network, deploy a small workload, verify it, and clean it up. AWS CloudFormation defines a two-Availability-Zone Virtual Private Cloud (VPC), public-routing and isolated private subnets, routing, private Amazon S3 access, and a deny-all baseline workload security group. An optional Amazon Linux 2023 web server demonstrates a real EC2 workload without making compute part of the default deployment.

**Default scope:** the stack always creates the 17-resource network foundation. The optional EC2 web server is disabled by default. You can explicitly include it only during a reviewed plan by adding `--with-web-server`; the plan then proposes four additional conditional resources (EC2 instance, web security group, IAM role, and instance profile). The optional server uses Systems Manager Session Manager rather than inbound SSH, requires IMDSv2, stores its root volume encrypted, and serves a public demonstration page over HTTP. It allocates a billable public IPv4 address and incurs EC2/EBS usage charges while running. Do not enable it without reviewing current Region-specific pricing and obtaining approval.

Start with the [First AWS Environment Guide](docs/first-aws-environment-guide.md) for beginner-friendly account preparation, security, cost controls, network concepts, and the end-to-end build sequence. The portfolio-wide requirements are documented in the [Production Delivery Standard](docs/production-delivery-standard.md), [Linux-first Implementation Standard](docs/linux-first-standard.md), and [Code Explanation Standard](docs/code-explanation-standard.md). Read the [Implementation Guide](docs/implementation-guide.md) before running any script; it explains why every source file exists, how the commands work, what they change, and how to verify them.

## Architecture

| Layer | Configuration |
|---|---|
| Network boundary | One dedicated VPC, IPv4 CIDR `10.20.0.0/16` |
| Public-routing tier | Two subnets, one in each of two distinct Availability Zones |
| Private application tier | Two isolated subnets, one in each of the same Availability Zones |
| Internet routing | Internet Gateway and one public route table |
| Private service access | S3 Gateway VPC Endpoint attached to both private route tables |
| Workload security | Security group with no ingress and no egress rules |
| Optional demonstration workload | One Amazon Linux 2023 EC2 web server, disabled by default |

```mermaid
flowchart TB
  Internet((Internet)) --> IGW[Internet Gateway]
  IGW --> PublicRT[Public Route Table]
  PublicRT --> PubA[Public Subnet — AZ A]
  PublicRT --> PubB[Public Subnet — AZ B]

  subgraph VPC["AWS VPC — 10.20.0.0/16"]
    PubA
    PubB
    PrivA[Private Subnet — AZ A] --> PrivRTA[Private Route Table — AZ A]
    PrivB[Private Subnet — AZ B] --> PrivRTB[Private Route Table — AZ B]
    PrivRTA --> S3[S3 Gateway Endpoint]
    PrivRTB --> S3
    SG[Workload Security Group — deny all]
  end
```

### Network behavior

- Public-routing subnets have an IPv4 default route to the Internet Gateway. They do not automatically assign public IPv4 addresses.
- Each private subnet has its own route table and no general IPv4 or IPv6 internet default route.
- Private subnets can access Amazon S3 through the S3 Gateway Endpoint without an Internet Gateway or NAT Gateway.
- The workload security group explicitly denies ingress and egress. A consuming service must add only its required rules in its own release.
- Subnet CIDRs are fixed for this release. Check for overlaps with existing VPC, on-premises, VPN, or Transit Gateway address spaces before connecting networks.

### Optional beginner web server

The default deployment has no EC2 instance and no dedicated public IPv4 address. To include a live workload in the first AWS environment, add `--with-web-server` to the **planning** command. The stack then conditionally creates an Amazon Linux 2023 EC2 instance in public subnet A, a web-only security group, an EC2 IAM role, and an instance profile.

The web server is deliberately constrained:

- Public inbound access is HTTP TCP port 80 only; inbound SSH (port 22) is not allowed.
- Outbound access is HTTPS TCP port 443 only, for the Systems Manager agent and package access.
- The EC2 role uses `AmazonSSMManagedInstanceCore`; administer the instance through AWS Systems Manager Session Manager, not an SSH key.
- Instance Metadata Service Version 2 (IMDSv2) is required.
- The root EBS volume is 8 GiB gp3, encrypted, and deleted when the instance terminates. Release tags are propagated to the volume for cleanup inventory.
- The page is a learning demonstration served over HTTP. Do not submit sensitive data or treat it as a production site.

AWS-provided Amazon Linux 2023 images generally include SSM Agent; the deployment still enables its service at boot. Session Manager requires the instance to be a managed node with an attached role and outbound connectivity to Systems Manager over HTTPS. <https://docs.aws.amazon.com/systems-manager/latest/userguide/ami-preinstalled-agent.html> <https://docs.aws.amazon.com/en_en/systems-manager/latest/userguide/session-manager-prerequisites.html>

## Resource and cost boundary

The 17-resource network foundation itself excludes EC2, NAT Gateways, RDS, load balancers, Elastic IP allocations, and paid interface endpoints. When the optional web-server flag is selected, the stack adds exactly four conditional resources: one EC2 instance, a web security group, an IAM role, and an instance profile.

AWS's published VPC pricing lists an in-use public IPv4 address at **US$0.005 per hour**. At 720 hours, that is US$3.60 per 30-day month for the address alone. EC2 instance runtime, EBS storage, data transfer, and any other services can add more. The exact EC2 cost depends on the chosen instance type, Region, operating system, and billing eligibility. Check the current [AWS VPC pricing](https://aws.amazon.com/vpc/pricing/) and [Amazon EC2 pricing](https://aws.amazon.com/ec2/pricing/on-demand/) before planning. S3 Gateway VPC Endpoints have no additional endpoint charge. <https://docs.aws.amazon.com/vpc/latest/privatelink/gateway-endpoints.html>

The optional web server is disabled by default. Do not enable it without reviewing current prices, setting budget alerts, and explicitly approving the EC2 and public IPv4 charges. AWS Budgets notifications are not hard spending caps.

## Prerequisites

- Ubuntu Server 22.04/24.04 or another supported Linux distribution.
- Bash 4+, Python 3.10+, Node.js 24, Git, and AWS CLI v2.
- An AWS account with a least-privilege role allowed to create and manage the CloudFormation and VPC resources in this template.
- A Region that exposes at least two available standard Availability Zones to the authenticated account.
- For live AWS operations, the exact 12-digit AWS account ID approved for this release.

### Install base tools on Ubuntu

```bash
sudo apt-get update
sudo apt-get install -y git python3 python3-venv curl unzip jq
```

Install Node.js 24 from the [official Node.js downloads](https://nodejs.org/en/download) and AWS CLI v2 from the [official AWS Linux installation guide](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html).

Verify versions:

```bash
bash --version
python3 --version
node --version
git --version
aws --version
```

## Authenticate to AWS securely

Use IAM Identity Center (SSO) or another short-lived federated role. Do not store access keys in the repository, shell scripts, or terminal history. Never send credentials or MFA codes in chat.

```bash
aws configure sso
aws sso login --profile portfolio-network
export AWS_PROFILE=portfolio-network
export AWS_REGION=us-east-1
aws sts get-caller-identity
```

Set `AWS_REGION` to the approved Region. The live deployment and deletion scripts independently check the account ID supplied by the release operator.

## Retrieve the source

```bash
git clone https://github.com/bonaventuresimeon/001-build-your-first-aws-cloud-environment.git
cd 001-build-your-first-aws-cloud-environment
```

## Run local validation

These commands do not authenticate to AWS and do not create cloud resources.

```bash
python3 -m json.tool infra/network-baseline.json >/dev/null
bash -n scripts/deploy.sh scripts/cancel-change-set.sh scripts/verify-deployment.sh scripts/destroy.sh scripts/audit-cleanup.sh tests/test-safety-guards.sh tests/test-cancel-change-set.sh
node scripts/validate-template.mjs
node --test tests/validate-template.test.mjs
bash tests/test-safety-guards.sh
bash tests/test-cancel-change-set.sh
shellcheck -s bash scripts/deploy.sh scripts/cancel-change-set.sh scripts/verify-deployment.sh scripts/destroy.sh scripts/audit-cleanup.sh admin/configure-portfolio-community.sh tests/test-safety-guards.sh tests/test-cancel-change-set.sh
```

The structural validator checks the two-AZ topology, subnet addressing, route associations, private S3 endpoint, deny-all baseline security group, optional EC2 workload controls, release tags, and prohibited resource types. Node tests exercise both the default-off behavior and the optional web-server configuration. Mock AWS safety tests exercise approval and cancellation logic without contacting AWS. ShellCheck inspects Bash code for common quoting, control-flow, and portability mistakes. None of these local checks substitutes for AWS service-side validation or live resource verification.

## Deployment preflight

The default command performs local validation only. It makes no AWS API calls.

```bash
bash scripts/deploy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION"
```

## Create and review the AWS change set

The first AWS operation validates the template in the selected account and creates a non-executed CloudFormation change set. It does not create the VPC, network, or EC2 resources. By default the change set contains the 17-resource network foundation; the optional web-server switch adds the four conditional web-workload resources.

```bash
bash scripts/deploy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --expected-account-id YOUR_12_DIGIT_AWS_ACCOUNT_ID \
  --plan

# Optional: include the EC2 web server in this plan (potentially billable).
# Do not use this option unless the EC2, EBS, and public IPv4 costs are approved.
bash scripts/deploy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --expected-account-id YOUR_12_DIGIT_AWS_ACCOUNT_ID \
  --plan \
  --with-web-server
```

The script verifies the authenticated account, discovers two different available standard Availability Zones, validates the CloudFormation template in AWS, creates the change set without executing it, and prints the exact change-set ARN and selected Availability Zones. Review the complete change set before any release execution.

Retrieve the proposed resource changes again with:

```bash
aws cloudformation describe-change-set \
  --stack-name aws-network-foundation-001-prod \
  --change-set-name YOUR_CHANGE_SET_ARN \
  --region "$AWS_REGION" \
  --include-property-values \
  --output json
```

The execution script accepts only an available initial CREATE change set that matches the approved account, Region, stack, three ownership tags, two distinct Availability Zone parameters, and either the exact 17-resource network foundation or that same foundation plus all four optional web-server resources. It checks that the `EnableWebServer` parameter matches the actual change set resources and refuses modifications, replacements, deletions, unexpected resource types, and partial web-server resource sets. The full resource and parameter values must still be reviewed manually before execution.

### Important: remove an abandoned change set

For a new stack, CloudFormation creates a `REVIEW_IN_PROGRESS` stack record when it creates a change set. That record has no template or resources, but it counts against the account's CloudFormation stack quota. It is not an active VPC deployment. If the plan is abandoned, remove both the change set and this empty stack record. <https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/cfn-console-create-stack.html> <https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/view-stack-events.html>

```bash
bash scripts/cancel-change-set.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --expected-account-id YOUR_12_DIGIT_AWS_ACCOUNT_ID \
  --change-set-arn YOUR_CHANGE_SET_ARN
```

The command above is read-only. To remove the abandoned plan, repeat it with `--execute` and `--confirm-change-set-arn YOUR_CHANGE_SET_ARN`. The script also requires the operator to type the full ARN. It will only remove an unexecuted CREATE change set on a verified, empty `REVIEW_IN_PROGRESS` stack with the portfolio ownership tags. It refuses deployed stacks and stacks with resource records.

```bash
bash scripts/cancel-change-set.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --expected-account-id YOUR_12_DIGIT_AWS_ACCOUNT_ID \
  --change-set-arn YOUR_CHANGE_SET_ARN \
  --confirm-change-set-arn YOUR_CHANGE_SET_ARN \
  --execute
```

## Execute the reviewed change set

Execution requires the same full ARN in both arguments, the reviewed account ID, explicit acknowledgement of possible AWS charges, and typing the full ARN again at the interactive prompt.

```bash
bash scripts/deploy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --expected-account-id YOUR_12_DIGIT_AWS_ACCOUNT_ID \
  --change-set-arn YOUR_CHANGE_SET_ARN \
  --confirm-change-set-arn YOUR_CHANGE_SET_ARN \
  --execute \
  --acknowledge-potential-charges
```

The script re-checks the change set and stack identity, tags, resource list, resource types, actions, and Availability Zone parameters. It then executes the exact reviewed change set and waits for CloudFormation to report `CREATE_COMPLETE`.

## Verify the live deployment

Run the read-only acceptance verifier after CloudFormation completes:

```bash
bash scripts/verify-deployment.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --expected-account-id YOUR_12_DIGIT_AWS_ACCOUNT_ID
```

It checks the deployed VPC, four subnet CIDRs and Availability Zone placement, route-table associations, Internet Gateway attachment, private default routes, S3 Gateway Endpoint state and route-table associations, and deny-all baseline workload security group. If the optional EC2 web server exists, it also checks that the instance is running in public subnet A, has a public IPv4 address, uses only its dedicated HTTP/HTTPS security group, requires IMDSv2, has an encrypted 8 GiB gp3 root volume, appears Online in Systems Manager, and returns the expected demonstration page over HTTP. It checks the CloudFormation resource inventory and ownership tags.

## Remove the deployed AWS network stack

Deletion is destructive and requires the expected AWS account, the exact stack-name confirmation flag, and a second interactive confirmation. This command is read-only:

```bash
bash scripts/destroy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION"
```

After reviewing the exact target and approving removal:

```bash
bash scripts/destroy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --expected-account-id YOUR_12_DIGIT_AWS_ACCOUNT_ID \
  --execute \
  --confirm-stack-name aws-network-foundation-001-prod
```

The deletion script waits for CloudFormation and then runs the read-only [cleanup audit](scripts/audit-cleanup.sh). That audit checks CloudFormation resource deletion records and searches for remaining resources tagged with the release-specific `ReleaseId=aws-network-foundation-001` tag, including the AWS Resource Groups Tagging API inventory.

A stack reaching `DELETE_COMPLETE` alone is not enough to certify cleanup: retained resources can appear with `DELETE_SKIPPED`, and deletion failures can leave billable resources behind. Review all audit output and the AWS Billing console after its reporting delay. Removing these release resources does not guarantee that the entire AWS account has no other charges. <https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/cfn-console-delete-stack.html>

## Security and operations

- No credentials, private keys, account IDs, or tokens are stored in source.
- The deployment, cancellation, verification, deletion, and cleanup scripts check the expected AWS account before live operations.
- Network resources carry release tags for targeted verification and cleanup.
- Workload security group ingress and egress are both denied by default.
- Private subnets have no general internet default route.
- No compute is created by default. The optional EC2 web server is separately selected during planning and has explicit EC2/EBS/public IPv4 costs.
- Application-specific access rules and service controls must be reviewed and released with the consuming application.
- The teardown script targets only the named stack after verifying its release ownership tags; unrelated account resources are out of scope.

## Operational evidence and release gates

This release is not accepted based on source code or local tests alone. Required evidence includes:

- Linux runtime and tool versions.
- Local structural, Node.js, Bash, and safety test output.
- A successful GitHub Actions run tied to the release commit.
- AWS CloudFormation service-side validation.
- An approved live deployment and resource-level verification.
- An approved deletion and residual-resource audit.
- Redacted terminal captures and AWS console screenshots from the actual run.
- Independent fresh-clone reproduction and QA approval.

See the [release acceptance criteria](docs/acceptance-criteria.md), [QA report](docs/qa-report.md), [implementation guide](docs/implementation-guide.md), and [AWS architecture and operational references](docs/aws-reference-architecture.md).

## AWS Region standard

The portfolio default AWS Region is **US East (N. Virginia), us-east-1**. Germany and Ireland remain documented exceptions for data-location or customer requirements. See the [AWS Region strategy](docs/region-strategy.md), including service-availability and latency trade-offs. A Region default does not guarantee every AWS service or feature is present there; verify each project's exact service requirements.

## Community and sponsorship

**GitHub Discussions is enabled.** The repository has Announcements, General, Ideas, Polls, Q&A, and Show and tell categories. The category forms and moderation guidance are documented in [Community and Sponsorship Setup](docs/community-and-sponsorship.md).

The repository Sponsorships feature is enabled, and the maintainer's **GitHub Sponsors profile has been approved and is public**: [github.com/sponsors/bonaventuresimeon](https://github.com/sponsors/bonaventuresimeon). The default-branch .github/FUNDING.yml now maps the repository Sponsor button to github: bonaventuresimeon. See [SUPPORT.md](SUPPORT.md) for the separate Skrill-to-Skrill transfer method. The Skrill recipient email, biwunor@gmail.com, is not a public checkout URL and is not listed as a custom funding link.

## Delivery status

- [x] Two-Availability-Zone CloudFormation network foundation authored with an optional, default-disabled Amazon Linux 2023 EC2 web server.
- [x] Ubuntu/Linux Bash deployment, change-set cancellation, verification, deletion, and residual-resource audit scripts authored.
- [x] Account verification, change-set ownership checks, explicit execution approval, and interactive destructive-action gates authored.
- [x] Structural, optional-web-server configuration, and mock-AWS safety tests authored.
- [x] Current-source local validation, Node architecture tests (14/14), Git Bash syntax parsing, and mock AWS deployment/cancellation safety suites; results and environment limitations recorded in the QA report.
- [ ] Successful GitHub-hosted CI run.
- [ ] AWS CloudFormation service-side validation.
- [ ] Approved live AWS deployment and resource verification.
- [ ] Approved teardown and verified residual-resource audit.
- [ ] Independent QA sign-off.