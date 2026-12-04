# 001: Provision a Secure AWS Network Foundation

**Track:** Cloud Engineering  
**Delivery status:** SOURCE IMPLEMENTED — LIVE AWS VALIDATION PENDING  
**Repository:** https://github.com/bonaventuresimeon/001-build-your-first-aws-cloud-environment

## Purpose

This release provisions the network foundation for AWS-hosted services. It creates a segmented Virtual Private Cloud (VPC), public ingress subnets, isolated application subnets across two Availability Zones, controlled routing, private Amazon S3 access, and a deny-all workload security group.

The architecture is built for real AWS deployment and is defined as code. It does not claim to be a complete application or a production release by itself. Application compute, service-specific network rules, monitoring, and deployment pipelines belong to the service releases that consume this network foundation.

For the portfolio-wide engineering requirements, see the [Production Delivery Standard](docs/production-delivery-standard.md) and [Linux-first Implementation Standard](docs/linux-first-standard.md).

## Architecture

| Layer | Configuration |
|---|---|
| Network boundary | One dedicated VPC, IPv4 CIDR `10.20.0.0/16` |
| Public tier | Two public subnets, one in each of two Availability Zones |
| Application tier | Two isolated private subnets, one in each of the same Availability Zones |
| Internet routing | Internet Gateway and one public route table |
| Private service access | S3 Gateway VPC Endpoint associated with both private route tables |
| Workload security | Security group with no ingress and no egress rules until application-specific rules are supplied |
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
    SG[Workload Security Group — deny all by default]
  end
```

### Network behavior

- Public subnets have a default route to the Internet Gateway. They do not contain EC2 instances or automatically incur public IPv4 address charges merely by existing.
- Private subnets have separate route tables. Neither private route table has a general internet default route.
- S3 traffic from private subnets can use the S3 Gateway Endpoint without an Internet Gateway or NAT Gateway.
- The workload security group is deny-all by default. A consuming application must add only its required ingress and egress rules.
- Subnet CIDRs are deliberately fixed for this release. Check for overlap with existing VPC, on-premises, VPN, or Transit Gateway address spaces before connecting networks.

## Resource and cost boundary

The CloudFormation stack contains network foundation resources only. It excludes EC2, NAT Gateways, RDS, load balancers, Elastic IP addresses, and paid interface endpoints.

AWS states that there is no additional charge for using a VPC and no additional charge for S3 Gateway VPC Endpoints. Other AWS usage, including data transfer and services later attached to this network, can still incur charges. Review the [AWS VPC pricing page](https://aws.amazon.com/vpc/pricing/) for the selected Region and current service conditions.

This foundation does not create compute instances or allocate public IPv4 addresses. Do not add billable services without reviewing their cost and obtaining explicit authorization.

## Prerequisites

- Ubuntu Server 22.04/24.04 or another supported Linux distribution.
- Bash 4+, Python 3.10+, Node.js 24, Git, and AWS CLI v2.
- An AWS account with a least-privilege role allowed to create and manage the CloudFormation and VPC resources in this template.
- A Region with at least two available Availability Zones.
- For live deployment, the exact 12-digit AWS account ID expected for the release.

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

Use IAM Identity Center (SSO) or another short-lived federated role. Do not store access keys in the repository, shell scripts, or terminal history, and never send credentials or MFA codes in chat.

```bash
aws configure sso
aws sso login --profile portfolio-network
export AWS_PROFILE=portfolio-network
export AWS_REGION=us-east-1
aws sts get-caller-identity
```

Set `AWS_REGION` to the Region selected for the release. The live deployment script separately checks the account ID supplied by the release operator.

## Retrieve the source

```bash
git clone https://github.com/bonaventuresimeon/001-build-your-first-aws-cloud-environment.git
cd 001-build-your-first-aws-cloud-environment
```

## Run local validation

These commands do not authenticate to AWS and do not create resources.

```bash
python3 -m json.tool infra/network-baseline.json >/dev/null
bash -n scripts/deploy.sh scripts/destroy.sh scripts/audit-cleanup.sh tests/test-safety-guards.sh
node scripts/validate-template.mjs
node --test tests/validate-template.test.mjs
bash tests/test-safety-guards.sh
```

The structural validator checks the two-AZ topology, subnet addressing, route associations, private S3 endpoint, deny-all security group, and prohibited resource types. Mock-AWS safety tests verify account-scoped deployment and deletion gates. Neither is a substitute for AWS service-side validation.

## Deployment preflight

The default command performs local checks only. It makes no AWS API calls.

```bash
bash scripts/deploy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION"
```

## Create and review the AWS change set

The deployment process is deliberately split into two operations. The first operation validates the template in AWS and creates a non-executed CloudFormation change set. It does not create VPC resources.

```bash
bash scripts/deploy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --expected-account-id YOUR_12_DIGIT_AWS_ACCOUNT_ID \
  --plan
```

The script checks the authenticated account, discovers the first two available Availability Zones visible to that account, passes those exact values to CloudFormation, validates the template, and creates a change set without executing it. It prints the selected Availability Zones and the change-set ARN. Review every resource action and property value in the returned change-set details before moving to execution.

You can retrieve the change-set details again with:

```bash
aws cloudformation describe-change-set \
  --stack-name aws-network-foundation-001-prod \
  --change-set-name YOUR_CHANGE_SET_ARN \
  --region "$AWS_REGION" \
  --include-property-values \
  --output json
```

The release executor accepts only an available, account- and Region-matched initial CREATE change set that contains the exact approved 17-resource network foundation, required ownership tags, and two distinct Availability Zone parameters.

## Execute the reviewed change set

Execution requires the same full change-set ARN in both arguments, the reviewed 12-digit account ID, explicit charge acknowledgement, and typing the complete ARN again at the interactive prompt.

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

The script verifies the change-set status, account, Region, release tags, parameters, logical resource IDs, resource types, and create-only actions before execution. It then waits for CloudFormation to report `CREATE_COMPLETE`. No AWS deployment takes place during local validation or the change-set planning operation.

## Verify deployed resources

```bash
aws cloudformation describe-stacks \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION"

aws cloudformation list-stack-resources \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION"

aws ec2 describe-subnets \
  --filters Name=tag:PortfolioSequence,Values=001 \
  --region "$AWS_REGION"

aws ec2 describe-route-tables \
  --filters Name=tag:PortfolioSequence,Values=001 \
  --region "$AWS_REGION"

aws ec2 describe-vpc-endpoints \
  --filters Name=tag:PortfolioSequence,Values=001 \
  --region "$AWS_REGION"
```

Verify that the stack is in a successful state, the four subnets occupy two distinct Availability Zones, the public route points to the Internet Gateway, each private subnet uses its own route table, the S3 Gateway Endpoint is associated with both private route tables, and the workload security group has no ingress or egress rules.

## Remove the AWS network stack

Deletion is a destructive action and requires the expected AWS account, an exact command-line confirmation, and a second interactive confirmation.

```bash
bash scripts/destroy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION"
```

After reviewing the target and deciding that it should be removed:

```bash
bash scripts/destroy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --expected-account-id YOUR_12_DIGIT_AWS_ACCOUNT_ID \
  --execute \
  --confirm-stack-name aws-network-foundation-001-prod
```

The deletion script waits for CloudFormation and then runs the read-only [cleanup audit](scripts/audit-cleanup.sh). That audit checks CloudFormation resource deletion records and searches for any remaining resources carrying the unique `ReleaseId=aws-network-foundation-001` tag, including resources surfaced by the AWS Resource Groups Tagging API. It fails when it finds retained or unexpectedly surviving resources.

CloudFormation can retain resources that have a retention policy or that fail deletion. A stack reaching `DELETE_COMPLETE` alone is not enough to certify cleanup; review `DELETE_SKIPPED` resources and any deletion failures. Review the AWS Billing console after its reporting delay. This release cannot guarantee that the entire AWS account has no other billable usage.

## Security and operations

- No credentials, private keys, account identifiers, or tokens are stored in source.
- The deployment script checks the authenticated AWS account against the expected 12-digit account ID.
- Persistent network resources carry `PortfolioSequence=001` and `ReleaseId=aws-network-foundation-001` tags for release-specific inventory and cleanup checks.
- Workload security group ingress and egress are both denied by default.
- Private subnets have no general internet route.
- No compute or paid network appliance is created by this foundation.
- Application-specific access rules and service controls must be reviewed and released with the consuming application.
- Changes to existing user infrastructure are out of scope; the teardown script only targets the named, tagged CloudFormation stack.

## Operational evidence and release gates

The release is not accepted based on source code or local tests alone. Required evidence includes:

- Linux runtime and tool versions.
- Local structural, Node.js, Bash, and safety test output.
- A successful GitHub Actions run tied to the release commit.
- AWS CloudFormation service-side validation.
- A successful live stack deployment and resource-level verification.
- A successful deletion and residual-resource audit.
- Redacted terminal captures and AWS console screenshots from the actual run.
- Independent fresh-clone reproduction and QA approval.

See [release acceptance criteria](docs/acceptance-criteria.md) and [QA report](docs/qa-report.md).

## Community and sponsorship

GitHub Discussions should host architecture reviews, operational questions, troubleshooting, and contribution proposals once repository Discussions are enabled. Never publish secrets or sensitive account details.

GitHub Sponsors links will only be added after the Sponsors profile is verified as approved and live. Sponsorship must not be represented as active before that check.

## Delivery status

- [x] Two-Availability-Zone CloudFormation network architecture authored.
- [x] Ubuntu/Linux Bash deployment, deletion, and residual-resource audit scripts authored.
- [x] Account verification, reviewed change-set execution, interactive confirmation, and cost acknowledgement gates authored.
- [x] Structural and mock-AWS safety tests authored.
- [ ] Current-source local test run and evidence refresh.
- [ ] Successful GitHub-hosted CI run.
- [ ] AWS CloudFormation service-side validation.
- [ ] Approved live AWS deployment and resource verification.
- [ ] Approved teardown and verified residual-resource audit.
- [ ] Independent QA sign-off.
