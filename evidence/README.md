# Release evidence register

This directory contains genuine execution records for the AWS Network Foundation release. Evidence must be tied to a commit and execution date and must describe the environment where the command actually ran.

## Current local evidence

- [local-validation-20261211T0839Z.md](local-validation-20261211T0839Z.md) and [local-validation-20261211T0839Z.log](local-validation-20261211T0839Z.log) record the fresh-clone repeat run on commit e560c471, including command output and exit code 0.

- [`local-validation-20261211T0754Z.md`](local-validation-20261211T0754Z.md) records the current work-branch JSON parse, structural validator, 14/14 Node tests, seven-file Git Bash syntax check, and both fake-AWS safety suites. It clearly identifies the Windows/Git Bash environment and remaining Linux, ShellCheck, cfn-lint, hosted CI, and AWS gates.

## GitHub community and sponsorship evidence

- [github-community-verification-20261211.md](github-community-verification-20261211.md) records the signed-in GitHub Sponsors approval notice, public profile route, repository Discussions state, default-branch funding mapping, and known limitations.
- [screenshots/20261211-github-sponsors-approval-dashboard.png](screenshots/20261211-github-sponsors-approval-dashboard.png) is the actual Firefox capture showing the approved-and-public dashboard message.
- [screenshots/20261211-github-sponsors-profile-preview.png](screenshots/20261211-github-sponsors-profile-preview.png) is the owner preview of the public profile.
- [screenshots/20261211-github-sponsors-checkout-preview.png](screenshots/20261211-github-sponsors-checkout-preview.png) is an owner checkout preview, not a payment receipt; no payment was submitted.
- These community screenshots do not count as AWS live-lab evidence.

## Required evidence before final acceptance

- Linux distribution and tool versions.
- Bash syntax-check output for every operational script and test.
- ShellCheck report for every Bash script.
- Node structural validator and architecture test results.
- Mock AWS deployment-safety and plan-cancellation test results.
- cfn-lint output for the committed CloudFormation template.
- Successful GitHub Actions run URL and commit SHA.
- AWS CloudFormation validate-template result from the approved account and Region.
- Redacted reviewed change-set details.
- Live stack status and resource verification output.
- Cleanup status, CloudFormation resource history, regional residual-resource inventory, and billing review after provider reporting delay.
- Independent clean-clone reproduction and QA sign-off.

## Evidence integrity rules

- Use UTC timestamps in filenames and include the commit SHA inside each text record.
- State the exact command, tool version, exit code, and environment for each result.
- Distinguish local validation, mocked tests, GitHub-hosted CI, AWS provider validation, live execution, and cleanup.
- Redact access keys, tokens, session credentials, private keys, email addresses, account identifiers where not required, and sensitive resource details before publication.
- Screenshots must come from the actual execution or AWS console. Never label a diagram or illustrative capture as live deployment evidence.
- Do not edit a failed output into a successful-looking result. Record the actual failure and the verified fix.

## Historical files

The existing files linux-shell-validation.txt, local-static-validation.txt, local-tests.txt, and powershell-guards.txt were captured for earlier source revisions. The earlier Linux test result used a minimal fixture and an older architecture. These files are historical only and must not be used as acceptance evidence for the current two-AZ implementation.

No current live AWS deployment or deletion evidence is present yet.