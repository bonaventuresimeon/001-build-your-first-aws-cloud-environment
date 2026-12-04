# Linux-first execution standard for the 330-repository portfolio

This standard applies to all 300 Cloud Engineering, DevOps, and Cybersecurity repositories and all 30 real-world applications.

## 1. Default execution environment

- Primary shell: Bash 4+.
- Primary learning VM: Ubuntu Server 22.04 LTS or 24.04 LTS.
- Other supported targets when appropriate: Amazon Linux 2023, Debian 12, and provider-supported Linux images.
- Cloud CI: GitHub Actions `ubuntu-latest`.
- Remote administration: SSH with key-based access, cloud-native session managers, or provider-managed access.
- Windows PowerShell is not the default command language.

A project that specifically teaches Windows Server, Active Directory, Sysmon, or Windows endpoint security may include a Windows target VM. Its cloud provisioning, orchestration, automation, and evidence collection should remain Linux-first wherever the tooling supports it.

## 2. Cloud CLI standards

| Provider | Linux CLI | Common services |
|---|---|---|
| AWS | `aws` | EC2, VPC, IAM, S3, EKS, ECS, Lambda, CloudFormation, CloudWatch, Systems Manager |
| Google Cloud | `gcloud` | Compute Engine, VPC, IAM, Cloud Storage, GKE, Cloud Run, Cloud Logging |
| Microsoft Azure | `az` | Virtual Machines, VNets, Entra ID, Blob Storage, AKS, Azure Monitor |

Use the provider-native CLI and services for provider-specific projects. Use Terraform/OpenTofu or other suitable infrastructure-as-code tools for portable concepts and multi-cloud work.

## 3. Shell and scripting rules

- All commands must run in a Linux terminal unless a project is explicitly about a non-Linux target.
- Use Bash scripts with `#!/usr/bin/env bash` and `set -Eeuo pipefail`.
- Quote variable expansions and validate all user-supplied arguments.
- Use explicit dry-run modes for destructive or billable operations.
- Require a deliberate execution flag before provisioning, deleting, or changing production-like resources.
- Never hard-code access keys, passwords, tokens, private keys, tenant secrets, or cloud account secrets.
- Prefer short-lived credentials, IAM roles, workload identity federation, managed identities, and SSO.
- Include Bash syntax checks and mock-based safety tests where practical.

## 4. Typical Ubuntu preparation

```bash
sudo apt-get update
sudo apt-get install -y git curl unzip jq python3 python3-venv make
```

Install provider CLIs from their official Linux installation instructions. Do not assume a CLI is preinstalled on a fresh cloud instance.

## 5. Authentication examples

AWS:

```bash
aws configure sso
aws sso login --profile project-lab
export AWS_PROFILE=project-lab
export AWS_REGION=us-east-1
aws sts get-caller-identity
```

Google Cloud:

```bash
gcloud auth login
gcloud config set project YOUR_PROJECT_ID
gcloud config set compute/region YOUR_REGION
gcloud auth list
```

Azure:

```bash
az login
az account show
az account set --subscription YOUR_SUBSCRIPTION_ID
```

Use placeholders in documentation. Never insert a real user's account ID, token, or secret into committed examples.

## 6. Infrastructure lifecycle

Every cloud repository should document the full lifecycle:
1. Prerequisites and tool installation.
2. Authentication and least-privilege permissions.
3. Architecture and network design.
4. Configuration and infrastructure code.
5. Validation and plan/dry-run.
6. Explicitly approved deployment.
7. Service-side verification and operational checks.
8. Monitoring, logging, and security controls.
9. Cost review and resource inventory.
10. Safe teardown and residual-resource checks.

Do not describe a local syntax check as proof that a cloud deployment works. Separate static validation, CI validation, provider-side validation, live execution, and independent reproduction.

## 7. Containers, Kubernetes, and CI/CD

Use Linux-native Docker/Podman, kubectl, Helm, Ansible, Terraform/OpenTofu, and provider CLIs as appropriate. GitHub Actions workflows should use Ubuntu runners unless the deployment explicitly tests a different operating system.

## 8. Evidence and quality assurance

Each project must include reproducible commands, expected outputs, tests, screenshots or terminal captures of important stages, troubleshooting notes, security and cost controls, and a clear status. Redact secrets, access tokens, personal data, and sensitive account identifiers from evidence.

## 9. Naming convention

Use numbered delivery headings in the form:

```text
001: Build Your First AWS Cloud Environment
002: (Delivery topic)
003: (Delivery topic)
```

Do not use `CAPSTONE`, `DEMO`, `PRACTICE`, or similar training labels in public-facing titles. Repository slugs may remain URL-safe, for example `001-build-your-first-aws-cloud-environment`.

## 10. Completion rule

A deliverable is accepted only after its documented operation has been reproduced from a clean Linux environment, applicable tests pass, cloud and deployment claims are supported by real evidence, teardown or retention is verified, and an independent QA report is signed off. A repository shell or README scaffold is not an accepted delivery.


## 11. Explain every code file for a beginner

Every Bash script, shell command, source file, configuration, infrastructure template, test, and CI workflow must explain why it exists and what work it performs. Use explanatory comments, docstrings, JSDoc, or format-native descriptions for important logic. Do not write comments that merely restate the next line.

Every code-bearing delivery must include `docs/implementation-guide.md` (or an equivalent) listing every source file and explaining its purpose, execution order, inputs, outputs, dependencies, permissions, side effects, cost and destructive risks, failure behavior, example commands, and verification method. Explain the relationship between scripts that call one another.

For JSON files, do not insert comments that would make the file invalid. Use native descriptions/metadata where supported and document important fields and resource IDs in the implementation guide. For YAML and workflow files, use valid YAML comments or the guide. Mocked tests must explain exactly what is mocked and what real provider behavior remains unverified.

Use plain language first and technical detail second. Define unfamiliar terms and explain all security-sensitive and billable commands before asking a beginner to run them. Public-facing descriptions should use real service, application, infrastructure, deployment, release, and operational terminology rather than demo, practice, toy, or classroom-project labels.

A delivery cannot pass independent QA while a source file is unexplained or its implementation guide is stale.
