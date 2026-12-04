# 001: Deploy a Multi-AZ AWS Network Foundation

**Domain:** Cloud Engineering · AWS Networking · Infrastructure as Code  
**Release status:** RELEASE HOLD — AWS SERVICE VALIDATION AND LIVE ACCEPTANCE PENDING  
**Primary implementation:** AWS CloudFormation · AWS CLI v2 · Bash · Ubuntu Linux

This repository defines a repeatable AWS network foundation for workloads that require public ingress boundaries and isolated application subnets across two Availability Zones. It is built as infrastructure that can be reviewed, deployed, operated, and removed through a controlled release process. It follows the portfolio-wide [production delivery standard](docs/production-delivery-standard.md) and [Linux-first implementation standard](docs/linux-first-standard.md).

## Service architecture

The CloudFormation stack provisions:

- One dedicated VPC with DNS support and hostnames.
- Two public ingress subnets in separate Availability Zones.
- Two isolated application subnets in the same two Availability Zones.
- An Internet Gateway and a public route table associated with the public subnets.
- Separate private route tables with no general internet default route.
- An S3 gateway VPC endpoint associated with both private route tables.
- A default-deny workload security group with no ingress or egress rules.

The stack deliberately does **not** provision compute, databases, load balancers, NAT Gateways, Elastic IP addresses, or paid interface endpoints. Subnets do not auto-assign public IPv4 addresses. The private application tiers have no general internet egress. These are deliberate security and cost boundaries, not missing deployment steps.

![Multi-AZ AWS network architecture](docs/architecture.svg)

### Production boundary

This is a reusable network foundation, not a complete application platform. Application teams must add workload-specific ingress and egress rules, identity boundaries, TLS termination, WAF where appropriate, logging, monitoring, backup, resilience, and service-specific controls through separately reviewed infrastructure. Do not attach a production workload to the default-deny security group without defining and reviewing its required network flows.

The architecture spans two Availability Zones for subnet placement. High availability of an application depends on the services deployed into those subnets and must be tested separately.

## Repository layout

- `infra/network-baseline.json` — CloudFormation network resources.
- `scripts/deploy.sh` — local validation, change-set planning, and account-scoped deployment.
- `scripts/destroy.sh` — guarded CloudFormation teardown.
- `scripts/validate-template.mjs` — local structural validation.
- `tests/` — automated architecture and deployment-safety tests.
- `.github/workflows/validate.yml` — Ubuntu-based continuous integration.
- `docs/` — architecture, operations, security, cost, acceptance, and QA records.
- `evidence/` — reproducible command output and verified release evidence.

## Supported execution environment

- Ubuntu Server 22.04 LTS or 24.04 LTS.
- Bash 4 or later.
- Python 3.10 or later.
- Node.js 24 or later.
- Git.
- AWS CLI v2.

Windows PowerShell is not the execution baseline. Run commands in a Linux terminal or an Ubuntu environment.

### Install local tooling on Ubuntu

```bash
sudo apt-get update
sudo apt-get install -y git curl unzip jq python3 python3-venv nodejs npm
```

Install AWS CLI v2 from the official AWS Linux installation instructions:
https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html

Confirm versions:

```bash
bash --version
python3 --version
node --version
npm --version
git --version
aws --version
```

## Retrieve the source

```bash
git clone https://github.com/bonaventuresimeon/001-build-your-first-aws-cloud-environment.git
cd 001-build-your-first-aws-cloud-environment
```

## Validate locally

These commands do not authenticate to AWS and do not make AWS API calls:

```bash
python3 -m json.tool infra/network-baseline.json >/dev/null
bash -n scripts/deploy.sh scripts/destroy.sh tests/test-safety-guards.sh
node scripts/validate-template.mjs
node --test tests/validate-template.test.mjs
bash tests/test-safety-guards.sh
```

The structural validator checks the intended resource boundary and network invariants. Local checks are not a substitute for AWS CloudFormation service-side validation.

## Authenticate to AWS

Use AWS IAM Identity Center (SSO), a short-lived assumed role, or another approved federated identity. Do not store access keys in this repository or pass secrets on command lines.

```bash
aws configure sso
aws sso login --profile network-foundation
export AWS_PROFILE=network-foundation
export AWS_REGION=us-east-1
aws sts get-caller-identity
```

Select a Region available to the account with at least two usable Availability Zones. Confirm the account and Region before creating a change set. Never share credentials, MFA codes, session tokens, or sensitive account output in issues or discussions.

## Create a CloudFormation change set

The default command performs local validation only:

```bash
bash scripts/deploy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION"
```

To ask AWS CloudFormation to create a non-executed change set for review:

```bash
bash scripts/deploy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --plan \
  --expected-account-id 123456789012
```

This contacts AWS but does not create the VPC or subnet resources. Inspect the generated change set:

```bash
aws cloudformation list-change-sets \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION"

aws cloudformation describe-change-set \
  --stack-name aws-network-foundation-001-prod \
  --change-set-name CHANGE_SET_NAME_OR_ARN \
  --region "$AWS_REGION"
```

Review every resource action, replacement, and parameter. A change set is a preview, not proof that the deployment will succeed.

## Execute an approved deployment

Execution requires all of the following:
- A reviewed account ID and Region.
- A reviewed CloudFormation change set.
- Explicit cost acknowledgement.
- A matching authenticated AWS account ID.
- A separate, deliberate execution command.

```bash
bash scripts/deploy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --execute \
  --acknowledge-potential-charges \
  --expected-account-id 123456789012 \
  --change-set-arn CHANGE_SET_ARN
```

Replace the account ID and change-set ARN with the exact values verified through your own AWS session. Do not send credentials to anyone. The script checks the change set's stack name, account, Region, status, and execution availability, then executes that exact reviewed change set. It does not silently create a replacement change set during execution.

## Verify the deployed network

```bash
aws cloudformation describe-stacks \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION"

aws cloudformation describe-stack-resources \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION"

aws ec2 describe-subnets \
  --filters Name=tag:PortfolioId,Values=001 \
  --region "$AWS_REGION"

aws ec2 describe-route-tables \
  --filters Name=vpc-id,Values=VPC_ID_FROM_STACK_OUTPUTS \
  --region "$AWS_REGION"

aws ec2 describe-vpc-endpoints \
  --filters Name=vpc-id,Values=VPC_ID_FROM_STACK_OUTPUTS \
  --region "$AWS_REGION"

aws ec2 describe-security-groups \
  --filters Name=vpc-id,Values=VPC_ID_FROM_STACK_OUTPUTS \
  --region "$AWS_REGION"
```

Confirm two distinct Availability Zones, subnet CIDRs, public route associations, the absence of a private internet default route, S3 endpoint associations with both private route tables, and empty ingress/egress rules on the baseline workload security group. Record the actual outputs with sensitive identifiers redacted.

## Remove the infrastructure

Inspect the target first:

```bash
bash scripts/destroy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION"
```

After explicit authorization, execute deletion:

```bash
bash scripts/destroy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --execute \
  --confirm-stack-name aws-network-foundation-001-prod \
  --expected-account-id 123456789012
```

The script checks the authenticated account, requires an exact stack-name confirmation, prompts for the exact stack name, and waits for CloudFormation deletion. Then inspect CloudFormation, EC2 VPC resources, VPC endpoints, and the billing console for residual resources or charges. A deleted stack does not prove that separately created or retained resources are gone.

If a change set was created but not deployed, remove it after review:

```bash
aws cloudformation delete-change-set \
  --stack-name aws-network-foundation-001-prod \
  --change-set-name CHANGE_SET_NAME_OR_ARN \
  --region "$AWS_REGION"
```

## Security controls

- No compute or database resources are created.
- No NAT Gateway or paid interface endpoint is created.
- No subnet automatically assigns public IPv4 addresses.
- Private route tables have no general internet route.
- The baseline workload security group denies all ingress and egress until explicit rules are added.
- Credentials are supplied through the AWS credential chain, not embedded in code.
- Deployment checks the expected AWS account ID.
- Destructive operations require an execution flag, exact resource name, account match, and interactive confirmation.
- Security changes must be reviewed against application traffic requirements before release.

See [Security and threat model](docs/security-threat-model.md).

## Cost controls

The template avoids compute, NAT Gateway, load balancer, database, Elastic IP, and paid interface endpoint resources. AWS pricing can change and other usage may still incur charges, including data transfer or services already active in the account. AWS states that gateway endpoints have no additional endpoint charge, and that creating and using a VPC itself has no additional charge; data transfer and other AWS services can still incur charges. Review current regional pricing before deployment. See [AWS gateway endpoint pricing](https://docs.aws.amazon.com/vpc/latest/privatelink/gateway-endpoints.html) and the [Amazon VPC FAQ billing guidance](https://aws.amazon.com/vpc/faqs/). AWS Budgets and alerts notify but do not impose a hard spending cap.

See [Cost and cleanup controls](docs/cost-and-cleanup.md).

## Release evidence and acceptance

This repository is not approved for production release until the release gates in [acceptance criteria](docs/acceptance-criteria.md) have evidence. Static validation, GitHub-hosted CI, AWS service-side validation, live deployment, operational verification, teardown, and independent reproduction are separate checks.

Current verified and outstanding work is tracked in the [QA report](docs/qa-report.md). Do not describe local mock tests as AWS deployment evidence.

## Engineering collaboration

Use GitHub Discussions for architecture reviews, operational questions, security feedback, and change proposals once Discussions are enabled. Contributions must include reproducible commands, test output, risk analysis, and rollback or cleanup instructions. Never publish credentials or sensitive account information.

## Sponsorship

GitHub Sponsors funding is conditional on the account's actual eligibility and an approved, active Sponsors profile. No live funding link is claimed here until that status is verified.

## Release status

- [x] Multi-AZ network architecture authored.
- [x] Infrastructure template and deployment controls updated on the main branch.
- [x] Local architecture and safety tests authored.
- [ ] Local test suite re-executed against this exact revision.
- [ ] GitHub-hosted CI passes.
- [ ] AWS CloudFormation service-side validation passes.
- [ ] Approved live deployment and route/security verification.
- [ ] Stack deletion and residual-resource inspection.
- [ ] Independent clean-Linux reproduction.
- [ ] Final release approval.
