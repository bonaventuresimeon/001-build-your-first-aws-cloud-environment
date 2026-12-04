# Code and script explanation standard

**Applies to:** all 300 Cloud Engineering, DevOps, and Cybersecurity deliverables and all 30 real-world applications.

## Purpose

A reader must not have to guess why a file exists or what a command is intended to do. Every authored code, script, configuration, test, deployment manifest, and automation workflow must explain its reason for existing and the work it performs.

The target reader may be new to the technology. Explain technical terms when first introduced and use plain language before deeper details.

## Two mandatory levels of explanation

### 1. Explanations inside the source

Add comments, docstrings, JSDoc, configuration descriptions, or equivalent explanations at the point where a reader needs them.

Each source file must make clear, as applicable:

- **Purpose:** what the file is responsible for.
- **Reason:** why the file exists and which operational need it serves.
- **Execution:** when, where, and by whom it is run.
- **Inputs:** arguments, environment variables, files, API responses, identities, and configuration it consumes.
- **Outputs:** files, return values, printed messages, API results, artifacts, or state it produces.
- **Side effects:** resources created, changed, deleted, network calls made, accounts accessed, data read or written, and costs that can result.
- **Safety behavior:** checks, approvals, dry-run modes, permissions, and actions it deliberately refuses.
- **Failure behavior:** important error cases, exit codes or exceptions, and what the operator should inspect.
- **Verification:** the command or test that demonstrates the intended behavior.

Not every function or line needs a comment. Explain the decision, risk, or behavior that is not obvious from the code itself. Never write comments that simply repeat the next line.

### 2. A file-by-file implementation guide

Every repository that contains implementation code must include `docs/implementation-guide.md` or an equivalent clearly named guide.

For every source-bearing file, the guide must state:

1. Exact file path and language or format.
2. Why the file exists.
3. What responsibility it owns.
4. How it works, in execution order.
5. Important variables, functions, commands, fields, and configuration settings.
6. What it reads, writes, creates, updates, deletes, or calls.
7. Dependencies, permissions, and environment requirements.
8. Whether it is safe to run locally, calls a live service, changes state, or may incur charges.
9. How to run it with an example using placeholders only.
10. Expected result and how to verify it.
11. Known limits, failure cases, recovery guidance, and links to related files.

When one file invokes another, explain the relationship and the correct order of execution.

## Language-specific requirements

### Bash and shell scripts

- Explain the shebang, shell version, and strict-mode settings.
- Explain variables, defaults, parameter parsing, validation, functions, pipelines, redirections, traps, and exit behavior when they matter.
- Explain every cloud CLI command: what it asks the provider to do, why that API is needed, and whether it changes resources.
- Identify read-only, plan, approval, execution, rollback, and cleanup phases.
- Mark destructive or billable commands clearly and explain all approval gates.
- Explain how to run the script and how to interpret success or failure.
- Prefer understandable names and small functions over compressed one-liners.

### Python

- Use module and function docstrings to explain purpose, inputs, outputs, side effects, exceptions, and assumptions.
- Explain non-obvious data transformations, API usage, security choices, and external dependencies.
- Include type hints and validation where they improve clarity.
- State whether a script is a local validator, API client, migration, administrative tool, or service component.

### JavaScript and TypeScript

- Explain the module's role and the responsibility of exported functions.
- Use JSDoc or TypeScript types to document inputs, outputs, thrown errors, and side effects.
- Explain asynchronous calls, event handling, retries, external API calls, authentication boundaries, and resource changes.
- Document the difference between static validation, mocked testing, and real provider calls.

### Infrastructure as Code

- Explain every resource group, important resource, parameter, condition, rule, output, and dependency.
- State what each resource creates in the provider and why the architecture needs it.
- Explain network exposure, identity permissions, data storage, encryption, retention, availability, and billing effects.
- Explain how to inspect a plan or change set before execution and how to remove the resources safely.
- Do not imply that parsing or linting proves provider-side validity or successful deployment.

### JSON and other formats that do not permit comments

Valid JSON must remain valid JSON. Do not insert JavaScript-style comments into JSON templates.

Use native descriptions and metadata where the format supports them. Otherwise, explain each important property and each resource in `docs/implementation-guide.md` or a linked reference document. The explanatory documentation must identify the exact JSON key or resource logical ID being discussed.

### YAML, GitHub Actions, containers, Kubernetes, and policy files

- Explain each workflow/job/stage, trigger, permission, runner, action, environment, and deployment gate.
- Explain what each container instruction or Kubernetes resource produces and why the service needs it.
- Explain security context, identity, ports, volumes, secret references, probes, limits, policies, and rollout behavior where present.
- Keep inline comments valid for the format. Use a separate guide when a format has no comment syntax or when a full explanation would make the file unreadable.

### Tests

Every test file must explain:
- Which behavior or failure it protects against.
- Why that behavior matters to the real service or operator.
- The fixture, stub, mock, or test data being used.
- Which external systems are intentionally not contacted.
- What a pass means and what it does not prove.

Mocked tests must never be described as live provider validation.

## Required language and teaching approach

- Start with a plain-language explanation, then give the accurate technical explanation.
- Define acronyms at first use.
- Explain why a safer or more expensive design was selected over alternatives.
- Use real service, resource, product, and application names.
- Do not call production-facing deliverables a demo, practice exercise, toy, or classroom project.
- Do not hide uncertainty: distinguish implemented behavior from behavior that has not been run or verified.
- Avoid unexplained abbreviations and unexplained copy-and-paste commands.
- Use placeholders such as `YOUR_ACCOUNT_ID`; never use or expose a real credential.

## Example of an adequate Bash explanation

```bash
#!/usr/bin/env bash
# Purpose: run the script with Bash found through the user's PATH.
# Why: Bash-specific arrays, parameter handling, and syntax are used below.
set -Eeuo pipefail
# -E: let ERR traps inherit into functions and subshell contexts where Bash supports it.
# -e: stop on many unhandled command failures; it has documented exceptions.
# -u: treat expansion of an unset variable as an error.
# -o pipefail: return a failed pipeline status when a command in the pipeline fails.
# These options improve failure visibility; they do not replace explicit error handling.
```

An explanation that merely says "strict mode" is not sufficient for a beginner.

## Example of an adequate cloud-command explanation

```bash
aws sts get-caller-identity --query Account --output text --region "$REGION"
```

Explain that AWS Security Token Service (STS) returns information about the identity used by the current AWS CLI session. The command reads the active credential chain; it does not create or delete infrastructure. The script compares the returned 12-digit account number with the separately approved account number so a deployment cannot silently run in a different account.

## Review checklist

- [ ] Every implementation file has a purpose and reason-for-existence explanation.
- [ ] Important code decisions have useful inline comments or docstrings.
- [ ] Every code-bearing file appears in the file-by-file implementation guide.
- [ ] Commands explain inputs, outputs, permissions, side effects, and cost/destructive potential.
- [ ] Tests explain their coverage and limitations.
- [ ] JSON remains standards-compliant; documentation explains keys and resources externally.
- [ ] A beginner can trace how the files work together and reproduce the supported behavior.
- [ ] Documentation matches the exact current source; stale or removed files are not described as active.

**Acceptance rule:** A code-bearing delivery is not ready for independent QA until its implementation and its explanations are both complete.
