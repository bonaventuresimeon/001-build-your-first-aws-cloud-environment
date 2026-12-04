# Project 001 QA report

**Status:** IN PROGRESS — NOT CERTIFIED

## Environment observed
- Windows desktop host: Phamous.
- AWS CLI v2 present.
- AWS credentials: not configured (NoCredentials from STS identity probe).
- Terraform: not installed.
- Docker CLI present; Docker Engine unavailable.
- C: approximately 0.13 GB free; D: approximately 5.97 GB free; removable E: approximately 15.43 GB free at audit time.

## Implemented
- CloudFormation network baseline authored.
- Five local Node.js tests passed; structural validator passed.
- All three PowerShell scripts passed parser checks.
- Deployment dry-run returned without creating resources; teardown guard refused deletion without confirmation.
- GitHub Actions validation workflow added.
- EC2 optional and disabled by default.
- No inbound security-group rules; Systems Manager role and IMDSv2 included.
- Deployment and destruction scripts require explicit confirmation flags.

## Local evidence captured
- evidence/local-static-validation.txt
- evidence/local-tests.txt
- evidence/powershell-guards.txt

## CI status
- GitHub Actions workflow is enabled and triggered on the main-branch push.
- The hosted job ended in failure before any job step ran; GitHub reported runner_id 0 and an empty steps array.
- A retry of the failed job produced the same pre-step failure.
- Therefore, hosted CI is NOT PASSING. The local test results were executed on Phamous, not by GitHub-hosted CI.

## Not yet verified
- AWS CloudFormation service-side validation.
- Any AWS deployment or live resource behavior.
- AWS Budget configuration and notification delivery.
- EC2 Systems Manager registration.
- Cleanup against a real AWS stack.
- Independent fresh-clone reproduction.
- Successful GitHub-hosted CI execution.

## Evidence policy
No live screenshots, deployment logs, or AWS test results are claimed until actually captured. The observed NoCredentials result is a blocker, not a passing test.
