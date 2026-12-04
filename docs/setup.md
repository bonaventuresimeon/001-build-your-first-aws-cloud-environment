# Linux setup and prerequisites

This guide explains how to prepare the Linux environment before building the first AWS environment in Project 001. It covers local checks only; setup does not create AWS resources.

## Why these tools are required

| Tool | Why it is required |
|---|---|
| Bash 4+ | Runs the deployment, plan-cancellation, verification, teardown, and audit scripts. The scripts use Bash argument parsing and arrays. |
| Git | Downloads the exact source revision and allows changes to be traced to commits. |
| Python 3 | Reads and validates JSON returned by AWS CLI and performs structured checks. |
| Node.js 24 | Runs the CloudFormation structural validator and architecture tests. |
| AWS CLI v2 | Communicates with AWS APIs during authenticated planning, execution, verification, and cleanup. It is not needed for local-only validation. |

## Supported workstation

Use Ubuntu Server 22.04 or 24.04 LTS, or another supported Linux distribution with the tools above. The repository is Linux-first; Windows PowerShell is not the execution path for this release.

Check versions:

```bash
bash --version
git --version
python3 --version
node --version
aws --version
```

## Install base packages on Ubuntu

```bash
sudo apt-get update
sudo apt-get install -y git python3 python3-venv curl unzip jq
```

- `apt-get update` refreshes the package index so the package manager knows which versions are available.
- `apt-get install` installs Git, Python and common command-line tools used for setup and inspection.
- Install Node.js 24 from the [official Node.js downloads](https://nodejs.org/en/download).
- Install AWS CLI v2 using the [official AWS Linux installation guide](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html).

The repository's Bash scripts also use Python 3 for parsing structured AWS responses. The GitHub Actions workflow installs Python on its clean Ubuntu runner.

## Retrieve the source

```bash
git clone https://github.com/bonaventuresimeon/001-build-your-first-aws-cloud-environment.git
cd 001-build-your-first-aws-cloud-environment
```

`git clone` downloads the source and commit history. `cd` changes the terminal's working directory so the following commands run against the correct files.

## Run local validation

```bash
python3 -m json.tool infra/network-baseline.json >/dev/null
bash -n scripts/deploy.sh scripts/cancel-change-set.sh scripts/verify-deployment.sh scripts/destroy.sh scripts/audit-cleanup.sh tests/test-safety-guards.sh tests/test-cancel-change-set.sh
node scripts/validate-template.mjs
node --test tests/validate-template.test.mjs
bash tests/test-safety-guards.sh
bash tests/test-cancel-change-set.sh
```

What these commands do:

1. Python parses the CloudFormation JSON and sends successful output to `/dev/null` because only parse success matters at this stage.
2. `bash -n` asks Bash to parse each shell file without executing its commands. It detects syntax errors; it does not prove cloud operations succeed.
3. The Node validator checks the intended resource topology, CIDRs, AZ parameters, routes, S3 endpoint, security-group defaults, ownership tags, and prohibited resources.
4. The Node test runner executes focused architecture assertions.
5. The two Bash test scripts put a fake AWS executable first in PATH. Their simulated calls are recorded in a temporary directory; the real AWS API is not contacted.

## Configure AWS authentication only when needed

Local checks above do not require AWS credentials.

For AWS-side planning, use IAM Identity Center (SSO) or another approved short-lived role. Do not store credentials in files or send them in chat.

```bash
aws configure sso
aws sso login --profile portfolio-network
export AWS_PROFILE=portfolio-network
export AWS_REGION=us-east-1
aws sts get-caller-identity --query '{Account:Account,Arn:Arn}' --output json
```

- `aws configure sso` stores the non-secret SSO profile configuration.
- `aws sso login` opens the approved identity-provider flow and obtains a temporary session.
- `AWS_PROFILE` tells the AWS CLI which profile to use for subsequent commands.
- `AWS_REGION` sets the intended Region.
- `get-caller-identity` reads the authenticated account and principal. It does not create infrastructure.

Keep the returned 12-digit account ID available locally because the release script requires you to supply the expected account ID independently.

## Continue to the release plan

Use the staged workflow in the main [README](../README.md):

- Default `scripts/deploy.sh` mode: local validation only.
- `--plan`: AWS template validation and a non-executed change set.
- `--execute`: executes one exact, reviewed CREATE change set after account verification and explicit approval.

A change set is a proposal, not a completed deployment. Do not run execution until you have reviewed its full details and approved any possible charges.
