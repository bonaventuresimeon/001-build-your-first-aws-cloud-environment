# 001: Provision a Secure AWS Network Foundation

**Track:** Cloud Engineering  
**Status:** ENGINEERING BUILD — LIVE VALIDATION PENDING  
**Repository:** https://github.com/bonaventuresimeon/001-build-your-first-aws-cloud-environment

## Beginner-friendly explanation

A cloud network foundation provides the segmented connectivity and controlled service access required by applications. This deployment provisions an AWS VPC with separate public and isolated private subnets, an Internet Gateway, routing, and private S3 access. Think of the VPC as a secured estate, subnets as separate zones, route tables as road signs, and security groups as traffic checkpoints.

You will use an Ubuntu/Linux terminal, Bash, Python 3, Git, and AWS CLI v2. The same workflow can run on an Ubuntu cloud VM or your local Linux workstation. This deployment follows the portfolio-wide [production delivery standard](docs/production-delivery-standard.md) and [Linux-first implementation standard](docs/linux-first-standard.md).

## Operational capabilities

By completing this deployment, you will be able to:
- Explain what a VPC, subnet, route table, Internet Gateway, and VPC endpoint do.
- Use Linux shell commands and AWS CLI to validate and deploy infrastructure.
- Read and understand an AWS CloudFormation template.
- Apply least-privilege access, credential hygiene, and cost-awareness.
- Verify deployed resources and safely remove the AWS network stack.

## Architecture and scope

- One dedicated VPC with DNS support.
- One public subnet and one isolated private subnet.
- Internet Gateway and public route table.
- Private S3 gateway endpoint.
- Security group with no inbound rules.
- Optional Amazon Linux 2023 EC2 workload, disabled by default and managed through Systems Manager rather than SSH.

This is a single-Availability-Zone network foundation, not a production high-availability architecture. A NAT Gateway is intentionally excluded to avoid recurring cost. The optional EC2 instance is placed in the public subnet and receives public IPv4 addressing when the subnet auto-assign setting applies. Its security group has no inbound rules; Systems Manager connectivity requires outbound access. EC2 runtime, public IPv4, data transfer, and related usage can incur charges. Review current regional pricing before enabling it.

## Prerequisites

- Ubuntu 22.04/24.04 or another supported Linux distribution.
- Bash 4+, Python 3.10+, Git, and AWS CLI v2.
- An AWS account and an authenticated role/user with narrowly scoped CloudFormation, EC2, and (only for the optional instance) IAM permissions.
- An AWS Region selected for the deployment.

### Install tools on Ubuntu

```bash
sudo apt-get update
sudo apt-get install -y git python3 python3-venv curl unzip jq
```

Install AWS CLI v2 using the official AWS Linux installation instructions:
https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html

Check versions:

```bash
bash --version
python3 --version
git --version
aws --version
```

## Configure AWS access securely

Prefer AWS IAM Identity Center (SSO), an assumed role, or another short-lived credential method. Do not paste access keys into scripts or commit credentials.

```bash
aws configure sso
aws sso login --profile portfolio-network
export AWS_PROFILE=portfolio-network
export AWS_REGION=us-east-1
aws sts get-caller-identity
```

Change the Region to one supported by your account. Never share the output if it contains account identifiers you consider private.

## Clone and inspect

```bash
git clone https://github.com/bonaventuresimeon/001-build-your-first-aws-cloud-environment.git
cd 001-build-your-first-aws-cloud-environment
```

## Validate locally

```bash
python3 -m json.tool infra/network-baseline.json >/dev/null
bash -n scripts/deploy.sh scripts/destroy.sh
python3 - <<'PY'
import json
from pathlib import Path
template = json.loads(Path("infra/network-baseline.json").read_text())
assert template["Parameters"]["DeployWorkloadInstance"]["Default"] == "false"
assert template["Resources"]["WorkloadSecurityGroup"]["Properties"]["SecurityGroupIngress"] == []
print("PASS: template parses; EC2 is opt-in; no inbound security-group rules.")
PY
```

## Deployment preflight

A non-mutating preflight is the default. It validates local inputs and prints the intended deployment without creating AWS resources.

```bash
bash scripts/deploy.sh --stack-name portfolio-001-network --region "$AWS_REGION"
```

## Deploy to AWS (optional; may incur charges)

First review the CloudFormation template and current prices for your Region. AWS Budgets and billing alerts are notifications, not hard spending caps.

To deploy the network baseline without EC2:

```bash
bash scripts/deploy.sh \
  --stack-name portfolio-001-network \
  --region "$AWS_REGION" \
  --execute \
  --acknowledge-potential-charges
```

The optional EC2 workload must be explicitly enabled:

```bash
bash scripts/deploy.sh \
  --stack-name portfolio-001-network \
  --region "$AWS_REGION" \
  --deploy-workload-instance \
  --execute \
  --acknowledge-potential-charges
```

## Verify the deployment

```bash
aws cloudformation describe-stacks \
  --stack-name portfolio-001-network \
  --region "$AWS_REGION"

aws cloudformation describe-stack-resources \
  --stack-name portfolio-001-network \
  --region "$AWS_REGION"

aws ec2 describe-vpcs \
  --filters Name=tag:Portfolio,Values=001 \
  --region "$AWS_REGION"
```

If EC2 was enabled, verify Systems Manager registration and connect through Session Manager. Do not open inbound SSH merely to make the workload work.

## Remove the AWS network stack

Deletion is also guarded. The script requires an explicit execution flag, an exact stack-name confirmation argument, and interactive confirmation.

```bash
bash scripts/destroy.sh --stack-name portfolio-001-network --region "$AWS_REGION"

bash scripts/destroy.sh \
  --stack-name portfolio-001-network \
  --region "$AWS_REGION" \
  --execute \
  --confirm-stack-name portfolio-001-network
```

After deletion, inspect CloudFormation and the AWS billing console for leftover resources. Resources created outside the stack, retained resources, snapshots, or logs may remain billable.

## Security and cost controls

- Never commit credentials, private keys, tokens, or account-specific secrets.
- Prefer short-lived credentials, MFA, and least-privilege IAM.
- No inbound SSH rule is created.
- Optional EC2 requires IMDSv2 and is disabled by default; enabling it can incur compute and public IPv4 charges.
- No NAT Gateway is provisioned.
- Review current regional pricing before deployment.
- Do not treat budgets or alerts as spending caps.

## Evidence and acceptance criteria

A deployment is not complete merely because its template parses or local tests pass. Required evidence includes:
- Linux environment and tool versions.
- Local validation and automated test output.
- Successful AWS CloudFormation service-side validation.
- Deployment and resource verification, if live deployment is approved.
- Cleanup confirmation and residual-resource inspection.
- Fresh-clone reproduction by an independent reviewer.
- Screenshots or terminal captures with secrets and sensitive account details redacted.

See [acceptance criteria](docs/acceptance-criteria.md) and [QA report](docs/qa-report.md).

## Discussions and contributions

Use GitHub Discussions for beginner questions, architecture reviews, troubleshooting, and improvement proposals when repository Discussions are enabled. Contributions should include reproducible steps, test output, and security/cost considerations. Never include credentials or sensitive account data in an issue or discussion. For the portfolio-wide Linux setup procedure, see [Portfolio community setup](docs/portfolio-community-setup.md) and `admin/configure-portfolio-community.sh`.

## Sponsorship

Sponsorship can support maintenance, operational documentation, testing, and future learning deployments. GitHub Sponsors availability depends on account and repository eligibility. Do not assume sponsorship is active until the repository's Sponsors feature and profile are verified.

## Delivery status

- [x] AWS network baseline authored.
- [x] Existing CloudFormation structural checks and Node.js tests recorded.
- [x] GitHub Actions workflow uses Ubuntu runners.
- [x] Linux-first deployment and teardown scripts added.
- [x] Linux Bash syntax and mock-AWS safety tests passed in a Linux execution container; see `evidence/linux-shell-validation.txt`.
- [ ] GitHub-hosted CI pass verified.
- [ ] AWS service-side validation.
- [ ] Approved live deployment and resource verification.
- [ ] Cleanup and independent reproduction.
- [ ] Final QA sign-off.
