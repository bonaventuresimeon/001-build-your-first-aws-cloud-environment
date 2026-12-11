# Project 001 local validation record — 2026-12-11

**Evidence type:** local source validation and mocked safety tests  
**Source revision tested:** `c45fe418c75c09e21284e3750059eda269cad080`  
**Repository branch:** `work/001-first-aws-environment-20261211`  
**Environment:** Windows workstation using Git for Windows Bash (not Ubuntu/WSL)  
**Execution window:** approximately 2026-12-11 07:49–07:56 UTC

## Tool versions

| Tool | Version |
|---|---|
| Bash | GNU bash 5.3.15(2)-release (x86_64-pc-cygwin) |
| Node.js | v24.21.0 |
| Python | 3.14.7 |
| Git | 2.56.0.windows.2 |
| ShellCheck | Not installed; not run |
| cfn-lint | Not installed; not run |

The workstation's WSL launcher could not mount its Ubuntu virtual disk. Git Bash was used for Bash checks. A temporary `python3` compatibility wrapper in the validation workspace invoked the verified Python 3.14.7 executable because the Windows Python launcher had a stale Python 3.11 registration. The wrapper was outside the repository and was not committed.

## Exact commands and results

The source files were copied from the named GitHub work-branch revision to a temporary validation directory. No source files in the user's working repository were modified by the test execution.

### 1. CloudFormation JSON parsing

```bash
python3 -m json.tool infra/network-baseline.json > /dev/null
```

**Result:** PASS (exit code 0). The 21-resource template parsed as valid JSON.

### 2. Structural validator

```bash
node scripts/validate-template.mjs
```

**Result:** PASS (exit code 0).

Output:

```text
PASS: two-AZ network, subnet addressing, routing, S3 endpoint, deny-all baseline, optional SSM-managed web server, IMDSv2, release tags, and cost-scope controls.
NOTE: structural validation only; AWS CloudFormation service-side validation remains a separate release gate.
```

### 3. Node architecture tests

```bash
node --test tests/validate-template.test.mjs
```

**Result:** PASS — 14 tests passed, 0 failed, 0 skipped.

The tests cover the 17-resource two-AZ network, parameter and CIDR rules, route and S3 endpoint layout, default-deny workload security group, default-off optional server, HTTP/HTTPS-only rule boundaries, no SSH ingress, Systems Manager role/profile, Amazon Linux 2023 AMI parameter, public subnet placement, IMDSv2, encrypted EBS, release-tag propagation, and prohibited extra services.

### 4. Bash syntax

```bash
bash -n \
  scripts/deploy.sh \
  scripts/cancel-change-set.sh \
  scripts/verify-deployment.sh \
  scripts/destroy.sh \
  scripts/audit-cleanup.sh \
  tests/test-safety-guards.sh \
  tests/test-cancel-change-set.sh
```

**Result:** PASS (exit code 0). All seven listed files parsed successfully.

### 5. Mock AWS deployment safety suite

```bash
bash tests/test-safety-guards.sh
```

**Result:** PASS (exit code 0).

Output:

```text
PASS: local-only preflight, account matching, AZ planning, explicit optional web-server planning, change-set scope, release-tag checks, cost acknowledgement, and interactive exact-ARN execution.
```

The test places a fake `aws` executable first in PATH and records simulated calls. The suite does not use real AWS credentials or call AWS services.

### 6. Mock AWS abandoned-plan cancellation suite

```bash
bash tests/test-cancel-change-set.sh
```

**Result:** PASS (exit code 0).

Output:

```text
PASS: cancellation preflight, exact ARN confirmation, REVIEW_IN_PROGRESS ownership, change-set removal, and placeholder stack cleanup.
```

The test uses a fake AWS CLI and does not delete or modify a real CloudFormation stack.

## Checks not performed

- ShellCheck v0.11.0 was not run. A temporary official Windows release archive download did not complete at the expected size or checksum; the partial archive was deleted.
- cfn-lint 1.62.0 was not run. A temporary `uvx` package-resolution attempt stalled without completing; the runner and temporary cache were stopped and removed.
- No static-analysis tool was installed globally, and no incomplete archive or package environment was retained.
- This was not a clean Ubuntu/Linux run. Git Bash compatibility does not replace the required Linux runner.
- GitHub Actions has not passed for the work-branch revision. The latest observed `main` workflow failed before runner assignment and reported no executed steps.
- No AWS CloudFormation `validate-template` API call was made.
- No CloudFormation plan/change set, EC2 instance, network stack, billable AWS resource, or live deployment was created.
- No teardown, residual-resource audit against a real AWS account, or billing review was performed.
- No independent fresh-clone reproduction or QA sign-off was performed.
- No screenshots are included in this record; actual AWS console evidence remains pending until a separately authorized live lab is performed.

## Evidence interpretation

This record proves the listed local JSON, Node.js, Bash syntax, and mocked safety checks passed on the stated Windows/Git Bash environment for the source revision identified above. It does **not** prove Linux-runner compatibility, AWS service-side template acceptance, live resource creation, application availability, cleanup in a real account, or production readiness.
