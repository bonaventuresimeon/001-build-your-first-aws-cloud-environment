# Setup and prerequisites

## Local prerequisites
- Windows PowerShell 5.1 or PowerShell 7.
- Git.
- AWS CLI v2 for cloud operations.
- Node.js 20+ for dependency-free local checks.

Terraform and Docker are not required for this CloudFormation-first project.

## Clone
    git clone https://github.com/bonaventuresimeon/001-build-your-first-aws-cloud-environment.git
    Set-Location 001-build-your-first-aws-cloud-environment

## Local validation
    node scripts/validate-template.mjs
    node --test tests/validate-template.test.mjs

These checks parse JSON and enforce project-specific invariants. They do not replace AWS CloudFormation service-side validation or a real deployment.

## AWS access
Use AWS IAM Identity Center / AWS SSO or another approved temporary-credential workflow. Do not put access keys in source files, command history, screenshots, or the repository. Enable MFA and use least privilege.

After establishing an approved session, verify identity without printing credentials:
    aws sts get-caller-identity --query '{Account:Account,Arn:Arn}' --output json

Choose the Region deliberately and check pricing and service availability there. Create an AWS Budget with actual and forecasted notifications before deploying. Budget alerts do not prevent charges.

## Dry run and deployment
    .\scripts\deploy.ps1 -StackName capstone-001-lab -Region us-east-1

A real deployment requires -Execute and -AcknowledgePotentialCharges. Enabling EC2 additionally requires -DeployDemoInstance. Review the template, Region, budget, permissions, and expected charges before using those flags.
