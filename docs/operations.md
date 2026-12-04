# Operations runbook

## 1. Authenticate

For IAM Identity Center, authenticate using the profile configured for your account:

```powershell
aws sso login --profile YOUR_PROFILE
aws sts get-caller-identity --profile YOUR_PROFILE
```

Confirm that the identity belongs to the intended lab account. Do not publish account IDs, ARNs, access keys, or tokens.

## 2. Preflight and validate

```powershell
.\scripts\preflight.ps1 -Profile YOUR_PROFILE
.\scripts\validate.ps1
.\scripts\policy-check.ps1
```

## 3. Review a plan

```powershell
.\scripts\deploy.ps1 -Profile YOUR_PROFILE
```

This runs a plan only. Inspect every resource and confirm that no unexpected resource types are proposed.

## 4. Apply only after approval

```powershell
.\scripts\deploy.ps1 -Profile YOUR_PROFILE -Apply
```

The script requires the operator to type `APPLY-001`. Never automate this confirmation in CI.

## 5. Verify

Verify:
- one VPC with the expected CIDR;
- two public and two private subnets in two Availability Zones;
- public route points to the Internet Gateway;
- private route table has no Internet default route;
- baseline security group has no ingress rules;
- no compute, NAT, EIP, or paid endpoint was created.

Capture real screenshots and CLI output in `evidence/`. Redact account IDs, ARNs, public IPs, usernames, and sensitive values before committing.

## 6. Destroy

```powershell
.\scripts\destroy.ps1 -Profile YOUR_PROFILE
```

The script requires the operator to type `DESTROY-001`. Verify in AWS that the VPC and all project resources are gone. Retain only sanitised evidence and Terraform source.
