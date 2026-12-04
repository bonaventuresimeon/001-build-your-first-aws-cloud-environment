# 001 — Build Your First AWS Cloud Environment

**Track:** Cloud Engineering  
**Status:** IN PROGRESS — implementation and validation underway

## Outcome

Build a reproducible AWS network foundation with Terraform: one VPC, two public subnets, two isolated private subnets across two Availability Zones, an Internet Gateway, explicit route tables, and a baseline security group with no inbound rules.

This first iteration creates **network foundations only**. It does not create EC2 instances, NAT Gateways, Elastic IP addresses, load balancers, databases, or paid VPC endpoints. AWS states that VPC usage itself and an Internet Gateway have no separate charge, but traffic and resources added later can incur charges. See [AWS VPC pricing](https://aws.amazon.com/vpc/pricing/) and [Internet Gateway pricing](https://docs.aws.amazon.com/vpc/latest/userguide/VPC_Internet_Gateway.html).

## Learning objectives

1. Explain VPC CIDR planning, subnets, Availability Zones, route tables, and Internet Gateways.
2. Distinguish a public subnet from a private subnet by its routing, not its name.
3. Build and change AWS infrastructure declaratively with Terraform.
4. Apply least-exposure defaults: no inbound security-group rules and no automatically assigned public IPv4 addresses.
5. Validate infrastructure code, review a plan, deploy only after explicit approval, and destroy lab resources safely.
6. Preserve reproducible evidence without publishing credentials or sensitive account details.

## Architecture

```mermaid
flowchart TB
  Internet((Internet))
  subgraph AWS["AWS Region — two Availability Zones"]
    subgraph VPC["VPC 10.20.0.0/16"]
      IGW["Internet Gateway"]
      PUBRT["Public route table — 0.0.0.0/0 → IGW"]
      PRVRT["Private route table — no Internet default route"]
      subgraph AZA["Availability Zone A"]
        PUB_A["Public subnet 10.20.0.0/24"]
        PRIV_A["Private subnet 10.20.100.0/24"]
      end
      subgraph AZB["Availability Zone B"]
        PUB_B["Public subnet 10.20.1.0/24"]
        PRIV_B["Private subnet 10.20.101.0/24"]
      end
      SG["Baseline security group — no ingress"]
    end
  end
  Internet <--> IGW
  IGW --- PUBRT
  PUBRT --- PUB_A
  PUBRT --- PUB_B
  PRVRT --- PRIV_A
  PRVRT --- PRIV_B
  SG -. future workloads .- VPC
```

## Repository layout

- `versions.tf` — pinned Terraform and AWS provider versions
- `variables.tf` — validated configuration inputs
- `main.tf` — VPC, subnets, gateways, route tables, associations, and security group
- `outputs.tf` — non-sensitive resource identifiers
- `terraform.tfvars.example` — safe example configuration
- `tests/` — provider-mocked Terraform plan tests
- `scripts/` — Windows PowerShell preflight, validation, policy, deploy, and destroy helpers
- `docs/` — architecture, security/cost decisions, operations, and troubleshooting
- `.github/workflows/` — automated Terraform checks

## Prerequisites

- An AWS account you own or are explicitly authorised to use.
- AWS CLI v2, configured through IAM Identity Center (SSO) or another approved credential provider.
- Terraform CLI **1.17.3** (pinned by this project).
- Git and PowerShell 7 recommended.

Do not place access keys, session tokens, private keys, or account-specific secrets in this repository. Terraform uses the standard AWS credential chain or the optional `aws_profile` input.

## Quick start — Windows PowerShell

```powershell
aws --version
terraform version
aws sso login --profile YOUR_PROFILE
.\scripts\preflight.ps1 -Profile YOUR_PROFILE
.\scripts\validate.ps1
.\scripts\policy-check.ps1
```

Copy the example variables only if you need to change defaults:

```powershell
Copy-Item terraform.tfvars.example terraform.tfvars
```

Review a plan first:

```powershell
.\scripts\deploy.ps1 -Profile YOUR_PROFILE
```

The default command is **plan-only**. No infrastructure is applied unless you deliberately pass `-Apply` and type `APPLY-001`:

```powershell
.\scripts\deploy.ps1 -Profile YOUR_PROFILE -Apply
```

## Validation

```powershell
terraform fmt -check -recursive
terraform init -backend=false
terraform validate
terraform test
.\scripts\policy-check.ps1
```

Terraform tests use a mocked AWS provider; they do not create cloud resources or require AWS credentials.

## Cost and safety guardrails

- No NAT Gateway, EC2 instance, Elastic IP, load balancer, RDS database, or interface endpoint is provisioned.
- No public IPv4 address is automatically assigned to subnet workloads.
- The security group has no inbound rules.
- Private subnets have no default route to the Internet Gateway.
- Review the plan and current AWS pricing before applying.
- Destroy the lab after the practical deployment and verify cleanup.

A VPC and Internet Gateway have no separate charge, but AWS may charge for other resources, public IPv4 addresses, and data transfer. Pricing changes; verify current regional pricing before deployment.

## Completion criteria

This project is not complete merely because code exists. It will be marked complete only after:
- [ ] Requirements and architecture are reviewed
- [ ] Formatting, init, validation, tests, and static policy checks pass
- [ ] A clean clone reproduces validation using only this documentation
- [ ] An authorised live AWS lab is deployed after explicit approval, or the live-lab blocker is honestly documented
- [ ] Actual command output and screenshots are captured and sanitised
- [ ] Destroy/cleanup is executed and independently verified
- [ ] Troubleshooting and final QA report are committed

## Evidence integrity

Only real command output, logs, screenshots, and test results belong in `evidence/`. Never fabricate screenshots or claim a deployment that did not occur. Evidence remains pending until actual execution.

## Progress

- [x] Manifest and public repository verified
- [x] Generic scaffold reviewed; project-specific scope established
- [ ] Terraform implementation validated
- [ ] Clean-room reproduction
- [ ] Authorised live lab and cleanup
- [ ] Independent CAPSTONE QA
