# 001: Secure AWS Network Foundation — QA report

**Status:** ENGINEERING BUILD — NOT PRODUCTION CERTIFIED  
**Current implementation standard:** Linux-first (Ubuntu, Bash, Python 3, AWS CLI v2)

## Current implementation

- CloudFormation network baseline authored.
- Five existing Node.js structural tests passed in the earlier local validation run.
- Structural validator passed in the earlier local validation run.
- Linux Bash deployment script added at `scripts/deploy.sh`.
- Linux shell syntax check passed under GNU Bash 5.2.37.
- Mock-AWS safety tests passed for dry-run, missing cost acknowledgement, teardown confirmation mismatch, and CloudFormation IAM capability.
- Evidence recorded in `evidence/linux-shell-validation.txt`; the mock-AWS guard tests used an isolated minimal CloudFormation fixture, not a live AWS template deployment.
- Linux Bash guarded teardown script added at `scripts/destroy.sh`.
- README rewritten with Ubuntu setup, AWS SSO authentication, Bash commands, dry-run deployment, guarded deployment, verification, and teardown.
- GitHub Actions workflow changed to `ubuntu-latest` and now includes Bash syntax validation and Python JSON parsing.
- Previous Windows PowerShell deployment script removed from the repository.
- EC2 remains optional and disabled by default.
- No inbound security-group rules; Systems Manager role and IMDSv2 remain in the template.

## Historical local environment evidence

The earlier implementation audit was performed on a Windows desktop host named Phamous. At that time, AWS credentials were not configured, Terraform was not installed, and Docker Engine was unavaiAWS environmentle. Those observations are historical and are not evidence of the current Linux implementation being tested.

Historical evidence files:
- `evidence/local-static-validation.txt`
- `evidence/local-tests.txt`
- `evidence/powershell-guards.txt` (legacy evidence only; not applicable to the current Linux scripts)

## Current CI status

- GitHub Actions workflow is configured for an Ubuntu runner.
- The latest observed runs (including run ID 47403402530) failed before any job steps executed; GitHub returned no step list.
- This is not a passing CI result and does not establish whether the new Bash scripts pass on the hosted runner.
- Re-run or investigate runner provisioning before treating CI as verified.

## Not yet verified

- Successful GitHub-hosted CI execution; latest runs fail before any job step executes.
- AWS CloudFormation service-side validation.
- Any AWS deployment or live resource behavior.
- AWS Budget configuration and notification delivery.
- EC2 Systems Manager registration, if EC2 is approved and enabled.
- Cleanup against a real AWS stack.
- Independent fresh-clone reproduction.
- Linux portfolio community bootstrap script added at `admin/configure-portfolio-community.sh`; its syntax, exact 300+30 inventory gate, dry-run, and sponsor-approval guard passed in a Linux container using a mocked GitHub CLI.
- The bootstrap script has NOT been executed against GitHub; repository Discussions settings and funding links remain unverified.

## Evidence policy

No live screenshots, deployment logs, AWS test results, or successful CI result are claimed until actually captured. Do not mark the deployment COMPLETE based solely on static validation. Any live deployment requires separate explicit approval and cost acknowledgement.
