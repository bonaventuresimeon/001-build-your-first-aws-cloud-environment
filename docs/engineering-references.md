# Engineering references used by this release

These upstream references explain the shell, validation, CI and infrastructure behaviors used by the implementation. They are listed so a beginner can read the primary documentation rather than relying only on summaries in this repository.

## Bash and shell quality

1. [GNU Bash Reference Manual](https://www.gnu.org/software/bash/manual/bash.html) — authoritative reference for arrays, parameter expansion, conditionals, pipelines, redirection, here-documents and shell control flow.
2. [ShellCheck](https://github.com/koalaman/shellcheck) — static analysis for Bash and POSIX shell. It identifies common syntax and semantic problems that are not found by syntax parsing alone.
3. [ShellCheck manual](https://github.com/koalaman/shellcheck/blob/master/shellcheck.1.md) — explains ShellCheck's command-line usage and severity options.

## Node.js and automated tests

4. [Node.js v24 test runner](https://nodejs.org/docs/latest-v24.x/api/test.html) — explains the built-in node:test runner used for the CloudFormation architecture tests.
5. [Node.js v24 file system API](https://nodejs.org/docs/latest-v24.x/api/fs.html) — explains the file reads used by the structural validator.
6. [Node.js v24 URL API](https://nodejs.org/docs/latest-v24.x/api/url.html) — explains URL-to-file-path conversion used to locate the template relative to the validator module.

## GitHub Actions

7. [GitHub Actions workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax) — documents workflow triggers, permissions, concurrency, jobs, runners and steps.
8. [GitHub-hosted runners](https://docs.github.com/en/actions/using-github-hosted-runners/about-github-hosted-runners) — explains the managed Ubuntu runner environments used by CI.

## CloudFormation metadata and change sets

9. [CloudFormation template Metadata syntax](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/metadata-section-structure.html) — custom metadata stores explanatory key/value information and does not itself create infrastructure resources. Do not place passwords or secrets in Metadata; AWS does not redact it.
10. [AWS CLI cloudformation deploy](https://docs.aws.amazon.com/cli/latest/reference/cloudformation/deploy.html) — documents how deploy creates and executes a change set by default, and how --no-execute-changeset creates a change set without executing it.
11. [Update CloudFormation stacks using change sets](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/using-cfn-updating-stacks-changesets.html) — explains how to create, inspect, and execute a change set.
12. [Execute a CloudFormation change set](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/using-cfn-updating-stacks-changesets-execute.html) — explains the resource-changing execution step.

## How to use these references

- Read the GNU Bash manual when a shell construct is unfamiliar.
- Use ShellCheck alongside bash -n: syntax parsing and static analysis catch different classes of issue.
- Read Node's test runner documentation to understand the names, output and lifecycle of each test.
- Read GitHub Actions documentation to understand which events run CI and what permissions a workflow receives.
- Read CloudFormation Metadata documentation to understand why the JSON template uses Metadata instead of invalid comments.
- Read the CloudFormation change-set references to understand why planning and resource execution are separate commands.

These references explain product behavior; they are not evidence that this specific release has passed CI, deployed to AWS, or completed cleanup. Those claims require actual execution records.


## Current infrastructure and release engineering references

12. [AWS VPC subnet route tables](https://docs.aws.amazon.com/vpc/latest/userguide/subnet-route-tables.html) — explains that every subnet is associated with one route table, how destinations and targets direct traffic, and why explicit route-table associations make network behavior easier to audit.
13. [AWS CloudFormation change sets](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/using-cfn-updating-stacks-changesets.html) — explains the plan/review/execute lifecycle. A change set shows proposed resource additions, modifications, deletions and replacements before execution; it does not guarantee the eventual operation will succeed.
14. [Create a CloudFormation change set](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/using-cfn-updating-stacks-changesets-create.html) — describes how a change set is created from a template and parameter values.
15. [Drift-aware CloudFormation change sets](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/drift-aware-change-sets.html) — explains how actual resource state can differ from the previous template and how a three-way comparison can make those differences visible. Support is resource-type dependent.
16. [AWS CloudFormation template validation](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/template-guide.html) — distinguishes basic provider template validation from local schema, property and best-practice checks.
17. [AWS CloudFormation Linter (cfn-lint)](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/cfn-lint.html) — validates JSON/YAML templates against resource provider schemas and additional rules. The docs explain installation, Region selection, exit codes and CI integration.
18. [AWS CloudFormation Validate (cfn-validate)](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/cloudformation-validate.html) — the current AWS documentation describes a local validator that can check template structure, references, security and best practices without AWS credentials after installation. Evaluate its availability and maturity before making it a mandatory CI dependency; do not assume it replaces provider-side validation.
19. [AWS Well-Architected Framework](https://docs.aws.amazon.com/wellarchitected/latest/userguide/waf.html) — provides a structured review across operational excellence, security, reliability, performance efficiency, cost optimization and sustainability.
20. [AWS Well-Architected cloud workloads](https://docs.aws.amazon.com/wellarchitected/latest/framework/workloads.html) — describes how to assess individual workloads after the foundational environment is established.
21. [GNU Bash set builtin](https://www.gnu.org/software/bash/manual/html_node/The-Set-Builtin.html) — authoritative detail for -e, -u, -E and pipefail, including important exceptions to errexit. This is why scripts must not claim that set -e catches every possible failure.
22. [GitHub Actions workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax) — documents triggers, permissions, concurrency, jobs, runners and steps.
23. [GitHub-hosted runners](https://docs.github.com/en/actions/using-github-hosted-runners/about-github-hosted-runners) — explains the managed Linux runner environment used by the validation workflow.

## How these references affect this release

- The route-table documentation supports the explicit association of every subnet with its intended route table.
- CloudFormation change-set documentation supports the separation between planning and an approved resource-changing execution.
- The drift documentation reinforces that the template is not proof of actual network state; service-side verification remains necessary.
- cfn-lint and cfn-validate provide local validation options, but their checks are not a substitute for AWS provider validation or an actual deployment.
- The Well-Architected Framework is a review lens, not a certification. This release must assess all six pillars and document trade-offs.
- Bash strict mode improves failure visibility but has documented exceptions. Scripts still need explicit return-code handling and tests around critical operations.
- GitHub Actions must be evaluated by its actual run result, job steps and logs. A queued or pre-step failure is not a passing CI result.

These are primary-source references. They explain tool and provider behavior; they do not prove that this repository's current source passed validation, that AWS resources were created, or that cleanup succeeded.
