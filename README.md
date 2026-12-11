# 001: Build Your First AWS Environment

**Track:** Cloud Engineering  
**Delivery status:** SOURCE IMPLEMENTED — LIVE AWS VALIDATION PENDING  
**Repository:** https://github.com/bonaventuresimeon/001-build-your-first-aws-cloud-environment

## Purpose

This project builds the secure starting foundation for your first AWS environment. It guides a beginner through account readiness, safe access, cost awareness, network design, infrastructure as code, verification, and cleanup. The deployable CloudFormation stack creates a dedicated Virtual Private Cloud (VPC), public-routing subnets, isolated private subnets across two Availability Zones, controlled routing, private Amazon S3 access, and a deny-all workload security group.

**Scope boundary:** the current stack builds the first environment's network foundation. It intentionally does not launch an EC2 server, database, container, load balancer, or application, and it does not allocate a public IPv4 address. This keeps the first build focused on understanding and verifying the core AWS environment before attaching a separately reviewed workload.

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
| Compute and managed services | None in this foundation release |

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

## Resource and cost boundary

The CloudFormation stack contains network foundation resources only. It excludes EC2, NAT Gateways, RDS, load balancers, Elastic IP addresses, and paid interface endpoints.

AWS documents no additional charge for VPC use itself and no additional endpoint charge for S3 Gateway VPC Endpoints. Other usage can still incur charges, including public IPv4 addresses, data transfer, and services later attached to this network. Review [AWS VPC pricing](https://aws.amazon.com/vpc/pricing/) for the selected Region before release. <https://docs.aws.amazon.com/vpc/latest/privatelink/gateway-endpoints.html>

This foundation does not create compute instances or allocate public IPv4 addresses. Do not add billable services without reviewing their cost and obtaining explicit authorization.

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

The structural validator checks the two-AZ topology, subnet addressing, route associations, private S3 endpoint, deny-all security group, release tags, and prohibited resource types. Mock AWS safety tests exercise approval and cancellation logic without contacting AWS. ShellCheck inspects Bash code for common quoting, control-flow, and portability mistakes. None of these local checks substitutes for AWS service-side validation or live resource verification.

## Deployment preflight

The default command performs local validation only. It makes no AWS API calls.

```bash
bash scripts/deploy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION"
```

## Create and review the AWS change set

The first AWS operation validates the template in the selected account and creates a non-executed CloudFormation change set. It does not create the VPC or networking resources.

```bash
bash scripts/deploy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --expected-account-id YOUR_12_DIGIT_AWS_ACCOUNT_ID \
  --plan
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

The execution script accepts only an available initial CREATE change set that matches the approved account, Region, stack, three ownership tags, two distinct Availability Zone parameters, and exact 17-resource network foundation. It refuses modifications, replacements, deletions, or unexpected resource types.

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

It checks the deployed VPC, four subnet CIDRs and Availability Zone placement, route-table associations, the Internet Gateway attachment, private default routes, S3 Gateway Endpoint state and route-table associations, and deny-all workload security group. It also checks the CloudFormation resource inventory and ownership tags.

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
- No compute or paid network appliance is created by this foundation.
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

## Community and sponsorship

The discussion category forms and setup instructions are in [Community and Sponsorship Setup](docs/community-and-sponsorship.md). Recommended categories cover announcements, general conversation, ideas, Q&A, and reproducible build reports. The repository Discussions feature still needs to be enabled in GitHub Settings before those categories become active.

See [SUPPORT.md](SUPPORT.md) for technical support and sponsorship information. Skrill-to-Skrill transfers can be addressed to the maintainer's registered Skrill email, `biwunor@gmail.com`; Skrill confirms that its registered email can be used to receive transfers from another Skrill user. This is not a public checkout URL. The GitHub Funding button remains pending a verified HTTPS Skrill link. GitHub Sponsors is separate and will only be advertised after the maintainer's profile has been approved.

## Delivery status

- [x] Two-Availability-Zone CloudFormation network architecture authored.
- [x] Ubuntu/Linux Bash deployment, change-set cancellation, verification, deletion, and residual-resource audit scripts authored.
- [x] Account verification, change-set ownership checks, explicit execution approval, and interactive destructive-action gates authored.
- [x] Structural and mock-AWS safety tests authored.
- [ ] Current-source local test run and evidence refresh.
- [ ] Successful GitHub-hosted CI run.
- [ ] AWS CloudFormation service-side validation.
- [ ] Approved live AWS deployment and resource verification.
- [ ] Approved teardown and verified residual-resource audit.
- [ ] Independent QA sign-off.
