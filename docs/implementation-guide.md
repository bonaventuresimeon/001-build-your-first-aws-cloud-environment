# Implementation guide: how Project 001 builds your first AWS environment

This guide explains why the source files exist, what work they perform, how they work together, what they change, and how a beginner can check their behavior.

## 1. What this project builds

Project 001 builds a secure first AWS environment. The CloudFormation template always creates a 17-resource network foundation: one VPC, four subnets across two Availability Zones, an Internet Gateway, route tables and associations, one S3 Gateway Endpoint, and one deny-all baseline workload security group.

A separate optional switch can add one Amazon Linux 2023 web server and its three supporting resources. That four-resource workload is disabled by default, so a learner can complete the network-only build without EC2 compute or a dedicated public IPv4 address. The optional server is selected only at planning time and requires a separate review of its EC2, EBS, public IPv4 and data-transfer costs.

Plain-language network model:

- The **VPC** is the private network boundary in AWS.
- A **subnet** is a range of addresses inside that boundary.
- An **Availability Zone (AZ)** is a separate physical location group within an AWS Region.
- A **route table** tells resources where to send network traffic.
- An **Internet Gateway (IGW)** is the VPC's internet-routing target.
- A **Gateway VPC Endpoint** provides a private route to a supported AWS service such as S3.
- A **security group** is a stateful network filter attached to supported resources.

The public subnets are public-routing subnets because their route table has a default route to the IGW. They do not automatically assign public IPv4 addresses. The optional EC2 server, when explicitly enabled, receives a public IPv4 address in public subnet A. The two private subnets have no general internet route. The S3 Gateway Endpoint is the only private service route defined here. The baseline workload security group begins with no inbound or outbound permissions.

The optional web server is a learning workload, not a production application. It accepts HTTP TCP 80 only, has no inbound SSH rule, uses outbound HTTPS TCP 443 for Systems Manager and package access, requires IMDSv2, and uses an encrypted EBS root volume. Its attached role uses the AWS-managed `AmazonSSMManagedInstanceCore` policy so the operator can connect with Systems Manager Session Manager. <https://docs.aws.amazon.com/systems-manager/latest/userguide/ami-preinstalled-agent.html> <https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-prerequisites.html>

The default network environment is a foundation rather than a complete security architecture. The optional HTTP page is not production-ready and must not receive credentials or sensitive data.

## 2. How the files fit together

The main execution path is:

1. `infra/network-baseline.json` declares the resources that CloudFormation should create.
2. `scripts/validate-template.mjs` checks important design invariants locally.
3. `tests/validate-template.test.mjs` runs focused architecture assertions.
4. `tests/test-safety-guards.sh` simulates AWS CLI responses and tests the deployment safety gates.
5. `tests/test-cancel-change-set.sh` simulates an abandoned plan and checks that cancellation cannot delete deployed resources.
6. `scripts/deploy.sh` provides local-only validation, AWS change-set planning, and separately approved change-set execution.
7. `scripts/verify-deployment.sh` queries AWS and compares the actual network with the design.
8. `scripts/destroy.sh` deletes a specifically identified temporary stack only after confirmation.
9. `scripts/audit-cleanup.sh` performs read-only checks for retained or residual resources.
10. `.github/workflows/validate.yml` runs automated source checks on a clean Ubuntu runner.

The GitHub community administration utility in `admin/configure-portfolio-community.sh` is separate from AWS infrastructure. It can manage Discussions and optional funding files across the 330-repository portfolio after explicit authorization. It has not been run against the repositories.

## 3. Infrastructure definition

### `infra/network-baseline.json`

**Language:** JSON CloudFormation template.

**Why it exists:** it declares the desired network architecture in a file that can be reviewed, tested, versioned and applied repeatedly. It avoids hand-creating slightly different networks through console clicks.

**What it does:** defines the VPC, four subnets, route tables, Internet Gateway, S3 Gateway Endpoint and deny-all security group. CloudFormation compares this desired state with the stack and creates the resource changes when an approved change set is executed.

**Important sections:**

| JSON key | Meaning |
|---|---|
| `AWSTemplateFormatVersion` | Identifies the CloudFormation template format version. |
| `Description` | Human-readable summary of the network foundation. |
| `Parameters` | Inputs supplied when the stack is planned, including the two AZ names. |
| `Rules` | Validates relationships between parameter values; this rule rejects choosing the same AZ twice. |
| `Resources` | Declares the AWS resources and their properties. |
| `Outputs` | Publishes identifiers such as the VPC, subnet and endpoint IDs after creation. |
| `Metadata` | Carries human-readable documentation about why the template and each resource exist. It does not create another AWS resource. |

JSON does not permit comments. Do not insert `//` or `/* ... */` into this file because that would make the template invalid JSON. The valid CloudFormation `Metadata` section and this guide explain the source instead.

**Resource-by-resource explanation**

| Logical resource ID | What CloudFormation creates | Why it is included |
|---|---|---|
| `VPC` | A VPC with CIDR `10.20.0.0/16` and DNS support | Provides the isolated network boundary containing all four subnets. |
| `PublicSubnetAzA` | Public-routing subnet `10.20.1.0/24` in AZ A | Provides a subnet in the first zone that uses the public route table. Public IPv4 auto-assignment is disabled. |
| `PublicSubnetAzB` | Public-routing subnet `10.20.2.0/24` in AZ B | Provides the second public-routing subnet in a different zone. |
| `PrivateSubnetAzA` | Private subnet `10.20.101.0/24` in AZ A | Provides isolated address space for workloads in the first zone. |
| `PrivateSubnetAzB` | Private subnet `10.20.102.0/24` in AZ B | Provides isolated address space for workloads in the second zone. |
| `InternetGateway` | An Internet Gateway object | Supplies the gateway target used by the public default route. It does not, by itself, expose a server to the internet. |
| `AttachInternetGateway` | An attachment between the IGW and VPC | Connects the gateway to the network so the route can use it. |
| `PublicRouteTable` | Shared route table for the two public-routing subnets | Gives both public-routing subnets the same routing policy. |
| `PublicDefaultRoute` | IPv4 route for `0.0.0.0/0` to the IGW | Sends non-local IPv4 destinations to the gateway for resources that later have appropriate addressing and security rules. |
| `PublicSubnetAzAAssociation` | Association between public subnet A and public route table | Makes sure subnet A uses the public-routing policy. |
| `PublicSubnetAzBAssociation` | Association between public subnet B and public route table | Makes sure subnet B uses the same public-routing policy. |
| `PrivateRouteTableAzA` | Dedicated route table for private subnet A | Keeps the first private subnet away from the public default route. |
| `PrivateRouteTableAzB` | Dedicated route table for private subnet B | Keeps the second private subnet independently routable and isolated. |
| `PrivateSubnetAzAAssociation` | Association between private subnet A and private route table A | Enforces the intended route policy for private subnet A. |
| `PrivateSubnetAzBAssociation` | Association between private subnet B and private route table B | Enforces the intended route policy for private subnet B. |
| `PrivateS3Endpoint` | S3 Gateway VPC Endpoint associated with both private route tables | Gives private subnets a route to S3 without a NAT Gateway or general internet route. |
| `WorkloadSecurityGroup` | Security group with empty ingress and egress rules | Creates a deny-all starting point; a service release must add only its reviewed traffic requirements. |
| `WebServerSecurityGroup` | Optional security group allowing inbound HTTP 80 only and outbound HTTPS 443 only | Public users can load the sample page, while SSH and unrelated egress remain blocked. |
| `WebServerRole` | Optional IAM role with EC2 trust and `AmazonSSMManagedInstanceCore` | Allows Systems Manager to manage the instance without an inbound SSH rule or embedded access keys. |
| `WebServerInstanceProfile` | Optional instance profile containing `WebServerRole` | Makes the IAM role available to the EC2 instance through the supported instance-profile mechanism. |
| `WebServerInstance` | Optional Amazon Linux 2023 EC2 instance in public subnet A | Runs the Apache sample page, uses IMDSv2, has an encrypted 8 GiB gp3 root volume, and is administered with Session Manager. |

**Important fields inside resources**

- `Type` identifies the CloudFormation resource type. For example, `AWS::EC2::Subnet` tells CloudFormation to create a subnet.
- `Properties` supplies the resource configuration. For a subnet, this includes its VPC, CIDR, AZ and public-IP auto-assignment behavior.
- `Ref` refers to another parameter or resource. For example, `VpcId: { Ref: VPC }` tells CloudFormation to use the VPC created by the logical resource named `VPC`.
- `Fn::Sub` substitutes values into a string. It is used to build the Region-specific S3 endpoint service name.
- `DependsOn` sets an explicit creation dependency. The public route waits for the Internet Gateway attachment.
- `Tags` attach ownership and management labels. The release-specific tag is used to find resources during cleanup.

**Parameters and AZ selection**

The template requires `AvailabilityZoneA` and `AvailabilityZoneB`. The deployment script asks AWS which standard AZs are available to the authenticated account in the chosen Region and supplies two distinct names. The CloudFormation rule provides another check against selecting the same zone twice.

**What the template deliberately does not create**

The network-only default does not create an EC2 instance or dedicate a public IPv4 address. The optional web-server configuration is the only permitted EC2 instance in this release. The stack never creates ECS/EKS clusters, databases, NAT Gateways, load balancers, Elastic IP allocations, or paid interface endpoints. No subnet automatically assigns public IPv4 addresses. No application traffic is opened in the baseline workload security group.

**Side effects and cost:** the template is only a declaration in Git. AWS resources are not created until a change set is executed. The network-only deployment does not create compute. If the optional web server is enabled, it creates a billable EC2 instance, encrypted EBS root volume, and public IPv4 address. AWS currently lists an in-use public IPv4 address at US$0.005/hour (US$3.60 for a 720-hour month), before EC2, EBS and data-transfer costs. Recheck [AWS VPC pricing](https://aws.amazon.com/vpc/pricing/) and [EC2 on-demand pricing](https://aws.amazon.com/ec2/pricing/on-demand/) for the selected Region before execution.

## 4. Operational scripts

### `scripts/validate-template.mjs`

**Language:** JavaScript (Node.js 24).

**Why it exists:** it catches design mistakes locally before an operator requests an AWS change set.

**How it works:**

1. Uses Node's file-system API to read `infra/network-baseline.json`.
2. Parses the text as JSON. If parsing fails, it prints the reason and exits unsuccessfully.
3. Checks that required logical resource IDs and the expected CloudFormation template version exist.
4. Checks that the two Availability Zone parameters use the correct AWS parameter type and that the CloudFormation rule rejects duplicate AZ values.
5. Converts IPv4 addresses and CIDR prefix lengths into address ranges. This makes it possible to detect overlapping subnet ranges and ranges outside the VPC.
6. Checks subnet references, AZ parameter references, and public IPv4 auto-assignment settings.
7. Checks the public route, the four subnet-to-route-table associations, private route isolation and the S3 endpoint association.
8. Checks that the baseline workload security group has no ingress or egress rules.
9. Checks that the optional server defaults to disabled and, when selected, uses the allowed instance types, Amazon Linux 2023 AMI parameter, SSM role, HTTP-only ingress, HTTPS-only egress, IMDSv2, encrypted root volume, and managed web-server bootstrap.
10. Rejects prohibited network and compute resource types, as well as extra EC2 instances.
11. Checks for expected release tags and credential-like strings.

**Important functions:**

- `ipv4ToInt(address)`: converts dotted IPv4 notation to a number so ranges can be compared.
- `cidrRange(cidr)`: calculates the inclusive start and end addresses represented by a CIDR block.
- `issues`: collects all detected problems so the operator can see several failures in one run.

**Side effects:** local file reads and terminal output only. It does not use AWS credentials or call AWS.

**Run it:**

```bash
node scripts/validate-template.mjs
```

**Expected success:** a PASS message listing the structural checks. It does not mean AWS has accepted the template or created resources.

### `scripts/deploy.sh`

**Language:** Bash 4+ with AWS CLI v2, Python 3 and Node.js.

**Why it exists:** it turns the manual deployment sequence into a repeatable, guarded command and separates local checks, AWS planning, and live creation.

**The three modes:**

1. **Default mode:** validates locally and exits without AWS API calls.
2. **Plan mode (`--plan`):** verifies the AWS account, discovers two available standard AZs, calls CloudFormation template validation, and creates a non-executed change set.
3. **Execution mode (`--execute`):** inspects one supplied change-set ARN, verifies its account/Region/stack/tags/resource actions, asks the operator to type the full ARN, and then executes that exact change set.

**Important Bash syntax explained:**

- `#!/usr/bin/env bash` asks the operating system to find Bash through the user's PATH.
- `set -Eeuo pipefail` enables stricter failure handling. `-e` exits on many unhandled command failures but has documented exceptions; `-u` treats unset variable expansion as an error; `-o pipefail` makes a pipeline report a failing command; `-E` makes an ERR trap inherit into functions and subshell contexts when one is defined. These settings improve error visibility but do not replace explicit checks.
- `STACK_NAME`, `REGION`, `EXPECTED_ACCOUNT_ID`, and the change-set variables keep operator inputs separate so the script can validate them before using them.
- The `while (($#))` and `case` block processes each command-line option. Unknown flags and missing values are rejected.
- `[[ ... =~ ... ]]` checks values against required formats such as the stack prefix, account number and change-set ARN.
- `ROOT_DIR` is derived from the location of the script so the template is found even when the command is launched from another working directory.
- The embedded Python blocks parse JSON from files or AWS CLI responses. This is used for structured checks rather than fragile text matching.

**Important AWS commands explained:**

- `aws sts get-caller-identity` reads the identity behind the current AWS CLI credential chain. The script extracts the 12-digit account number and compares it with the separately supplied expected account. It does not create infrastructure.
- `aws ec2 describe-availability-zones` reads the available AZ names in the chosen Region. It does not create subnets.
- `aws cloudformation validate-template` asks CloudFormation to validate the template. It does not create the VPC.
- `aws cloudformation deploy --no-execute-changeset` creates a change set and exits without executing the proposed changes. It may leave a `REVIEW_IN_PROGRESS` placeholder stack for a new stack.
- `aws cloudformation list-change-sets` lists change sets available for the stack.
- `aws cloudformation describe-change-set` retrieves the exact provider-side change set and its planned resource actions.
- `aws cloudformation execute-change-set` is the live mutation boundary. It creates the approved network resources.
- `aws cloudformation wait stack-create-complete` waits until CloudFormation reports that the stack creation operation is complete.
- `aws cloudformation describe-stacks` reads the resulting stack status.

**Optional web server planning:** add `--with-web-server` to `--plan` only. The script adds `EnableWebServer=true` to the CloudFormation parameter overrides and passes `CAPABILITY_IAM` because the conditional resources include an IAM role and instance profile. The flag is rejected outside planning mode.

**What the execution checks protect against:** wrong account, wrong Region, an unowned stack, a stale or unavailable change set, a resource set other than the exact 17-resource base or base plus all four optional web resources, a mismatch between the `EnableWebServer` parameter and the resource set, resource updates or deletes instead of the expected initial creates, missing release tags, duplicate AZ values, and mistyped change-set confirmation.

**Side effects and cost:** default mode is local-only. Plan mode makes AWS read/validation calls and creates change-set metadata/placeholder state but does not create the VPC or EC2 resources. Execution of the default plan creates the 17 network resources. Execution of the optional plan also creates the four conditional web-server resources and can incur EC2, EBS, public IPv4 and data-transfer costs. Both require the expected account ID, exact change-set ARN, charge acknowledgement and interactive confirmation.

### `scripts/cancel-change-set.sh`

**Language:** Bash with AWS CLI v2 and Python 3.

**Why it exists:** when a new-stack plan is abandoned, the non-executed change set and its empty CloudFormation placeholder should be removed cleanly.

**How it works:**

1. Default mode prints the exact stack, Region and change-set ARN and exits without contacting AWS.
2. Execution mode reads the caller identity and checks the expected account.
3. It describes the change set and confirms its ARN, stack, account, Region, CREATE type, eligible unexecuted status and release tags.
4. It describes the stack and requires `REVIEW_IN_PROGRESS` with the same ownership tags.
5. It lists stack change sets and refuses if unexpected plans exist.
6. It lists stack resources and refuses if any resources exist.
7. It requires the operator to type the full change-set ARN.
8. It deletes the change set first, deletes the empty placeholder stack second, waits, and checks that the stack appears as `DELETE_COMPLETE`.

**Why the resource check matters:** this command is for an empty planning placeholder, not for an already deployed stack. It intentionally refuses anything containing stack resources.

**Side effects:** with `--execute`, it deletes only the verified unexecuted change set and empty placeholder stack. It does not delete a deployed VPC.

**Run the local/default inspection mode:**

```bash
bash scripts/cancel-change-set.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --expected-account-id YOUR_12_DIGIT_AWS_ACCOUNT_ID \
  --change-set-arn YOUR_CHANGE_SET_ARN
```

For the execution form, see the README and confirm the complete ARN.

### `scripts/verify-deployment.sh`

**Language:** Bash with AWS CLI v2 and Python 3.

**Why it exists:** CloudFormation reporting success is not the same as verifying every live route, subnet, endpoint and security rule.

**How it works:**

1. Checks the expected account.
2. Creates a temporary working directory. The Bash EXIT trap removes it whether the script succeeds or fails.
3. Saves the CloudFormation stack and resource inventory responses to temporary JSON files.
4. Uses Python to check the stack status, release tags, exact 17 network resource IDs, and—if enabled—all four optional web-server resource IDs, types, statuses and physical IDs.
5. Calls read-only EC2 Describe APIs for the VPC, subnets, route tables, IGW, S3 endpoint and baseline security group.
6. If the optional web server exists, describes the EC2 instance, its web security group and EBS root volume, then polls Systems Manager until the instance is Online. It also retries the public HTTP request until the expected welcome page responds or the verification window expires.
7. Uses Python to compare actual AWS responses with the approved CIDRs, AZ grouping, route associations, endpoint placement, default-deny baseline security group, optional HTTP/HTTPS boundaries, instance type, IMDSv2 and encrypted root volume.
8. Prints PASS only if all checks succeed.

**Side effects:** read-only AWS API calls and temporary local files. It does not create or delete AWS resources.

**Limit:** the network-only deployment has no running workload. If the optional web server is enabled, the verifier performs one basic HTTP page check and confirms SSM registration. It does not test HTTPS, application authentication, load, high availability of an application, or customer experience. It also prints resource identifiers, public IP, and AZ names; redact these in public evidence.

### `scripts/destroy.sh`

**Language:** Bash with AWS CLI v2 and Python 3.

**Why it exists:** temporary network infrastructure needs a controlled deletion path, but accidental deletion of an unrelated or enduring network must be prevented.

**How it works:**

1. Default mode displays the exact deletion target and performs no AWS calls.
2. Execution mode requires `--execute`, the exact stack name in `--confirm-stack-name`, the expected 12-digit account ID and a running AWS CLI session.
3. It verifies the actual account number.
4. It reads stack tags and requires `PortfolioId=001`, `PortfolioSequence=001`, and `ReleaseId=aws-network-foundation-001`.
5. It asks the operator to type the exact stack name again.
6. It calls `aws cloudformation delete-stack` and waits for CloudFormation deletion to complete.
7. It invokes `scripts/audit-cleanup.sh`.

**Destructive boundary:** `delete-stack` is the first command here that requests deletion of live resources. Do not use it on a network that is still supporting active applications or other dependencies.

### `scripts/audit-cleanup.sh`

**Language:** Bash with AWS CLI v2 and Python 3.

**Why it exists:** deletion must be verified beyond a successful command response. Retained resources, failed deletions, or separately created resources can remain.

**How it works:**

1. Verifies the AWS account.
2. Retrieves CloudFormation resource history and requires every returned resource record to be `DELETE_COMPLETE`.
3. Calls read-only EC2 inventory APIs for VPCs, subnets, IGWs, route tables, security groups, endpoints, instances, volumes, network interfaces and Elastic IP addresses, filtering for this release's tag.
4. Calls the Resource Groups Tagging API to find resources across supported services with the unique release ID tag.
5. Fails if any matching resource remains.

**Side effects:** read-only provider API calls; no deletions. If resources remain, a human must establish ownership and decide the next action. Do not delete anything merely because it has a similar name.

**Limit:** this audit covers the selected Region and services that support the queries/tags used. It does not prove that the entire AWS account has zero charges. Review billing after its reporting delay.

## 5. Community administration script

### `admin/configure-portfolio-community.sh`

**Language:** Bash with GitHub CLI (`gh`).

**Why it exists:** the portfolio needs consistent GitHub Discussions settings across 300 numbered learning repositories and 30 application repositories.

**Default behavior:** read-only inventory check and dry-run. It verifies the expected 300 + 30 repository naming sequence before changing anything.

**Execution behavior:**

- Verifies GitHub CLI is installed and authenticated.
- Lists repositories for the configured owner.
- Separates numbered learning repositories from `app-NN-` applications.
- Requires exactly 300 learning and 30 application repositories and checks every expected number exists.
- Enables Discussions where they are disabled and reads the repository setting again to verify the change.
- Optionally adds a `.github/FUNDING.yml` file when both funding flags are supplied. It preserves existing funding files.
- Reports enabled, already-enabled, created, already-present and failed counts.

**Side effects:** `--execute` changes GitHub repository settings and, when the funding flags are used, adds files to repositories. It does not contact AWS.

**Important limitation:** the `--sponsors-profile-approved` flag is an operator assertion, not an automated verification of GitHub Sponsors eligibility. Verify that the profile is actually approved and live before supplying the flag. This utility has not been run against the portfolio repositories yet.

See [portfolio community setup](portfolio-community-setup.md).

## 6. Tests

### `tests/validate-template.test.mjs`

Uses Node's built-in test runner and reads the local CloudFormation JSON fixture. It asserts the required resource set, AZ parameter rule, CIDR plan, no public-IP auto-assignment, routing, endpoint, default-deny security group and cost exclusions.

A passing test means those source-level assertions are true. It does not send an API request to AWS.

### `tests/test-safety-guards.sh`

Creates a temporary fake AWS CLI at the beginning of PATH. When `scripts/deploy.sh` runs, it calls the fake executable. The test records each attempted call and returns predictable JSON. This lets it verify that missing approval, wrong accounts and invalid change-set confirmations do not reach an execution command.

It also tests the default network-only planning path, the explicit optional web-server planning path, and the approved execution path. The mock fixture must confirm the optional parameter and four-resource set match. It does not provision or delete actual AWS resources.

### `tests/test-cancel-change-set.sh`

Uses a fake AWS CLI to represent an unexecuted change set and an empty `REVIEW_IN_PROGRESS` stack. It checks that default mode makes no API calls, exact interactive approval is required, change-set deletion precedes placeholder deletion, and the completed placeholder status is verified.

It does not test the real AWS CloudFormation service.

## 7. Continuous integration

### `.github/workflows/validate.yml`

**Format:** GitHub Actions workflow YAML.

**Why it exists:** run the same automated checks on a clean Ubuntu environment for main-branch pushes, pull requests, or manual dispatch.

**Workflow stages:**

| Stage | Why it runs |
|---|---|
| Checkout source | Gives the runner the exact repository revision being tested. |
| Set up Node.js 24 | Provides the runtime for the validator and built-in test runner. |
| Set up Python 3 | Provides JSON-response parsing required by the scripts and tests. |
| Bash syntax validation | Parses the shell scripts without executing AWS operations. |
| Mock AWS safety tests | Exercises deployment and deletion gates without credentials or real API calls. |
| Structural validator | Checks the committed network definition. |
| Node architecture tests | Runs individual assertions and reports failures by test name. |
| JSON parser | Rejects malformed JSON. |
| cfn-lint | Checks CloudFormation resource schema and template rules before a live AWS check. |

The workflow has `contents: read`, does not receive AWS credentials, and does not deploy infrastructure. A successful CI run is not proof that AWS accepted or deployed the stack.

## 8. Supporting files

| File | Why it exists |
|---|---|
| `.gitignore` | Prevents common credentials, local environment files, Terraform state, logs and generated dependencies from being added accidentally. It is a convenience filter, not a secret scanner. |
| `SECURITY.md` | Explains how to report security issues and lists the current security assumptions. |
| `docs/architecture.md` | Explains network tiers, address plan, traffic boundaries and exclusions. |
| `docs/aws-reference-architecture.md` | Links official AWS guidance that supports the design and operational decisions. |
| `docs/cost-and-cleanup.md` | Explains likely cost exposure and the cleanup sequence. |
| `docs/decisions.md` | Records why key architecture choices were selected and their trade-offs. |
| `docs/operations-runbook.md` | Gives the release operator a repeatable operational checklist. |
| `docs/operations.md` | Explains deployment, post-deployment verification, cancellation, failure handling and teardown. |
| `docs/setup.md` | Explains Linux tools, installation, source retrieval and AWS authentication. |
| `docs/security-threat-model.md` | Identifies assets, trust boundaries, threats, controls and residual risks. |
| `docs/acceptance-criteria.md` | Defines the evidence required before release acceptance. |
| `docs/qa-report.md` | Records what is implemented, what has been validated, and what remains unverified. |
| `docs/code-explanation-standard.md` | Defines the beginner-first code explanation standard applied across all 330 repositories. |
| `docs/production-delivery-standard.md` | Defines the engineering, security, operational, evidence, cost and release requirements for all 330 repositories. |
| `docs/linux-first-standard.md` | Defines the Linux-first implementation and execution baseline. |
| `docs/portfolio-community-setup.md` | Explains the separate community administration process. |
| `evidence/README.md` | Defines what real execution evidence should be recorded and how it must be redacted. |

The prior PowerShell helper scripts have been removed from the active release because Bash is the default execution path. Historical PowerShell evidence is retained only as legacy history and is not evidence for the current Bash implementation.

## 9. Safe command sequence

### Local checks — no AWS credentials required

```bash
python3 -m json.tool infra/network-baseline.json >/dev/null
bash -n scripts/deploy.sh scripts/cancel-change-set.sh scripts/verify-deployment.sh scripts/destroy.sh scripts/audit-cleanup.sh tests/test-safety-guards.sh tests/test-cancel-change-set.sh
node scripts/validate-template.mjs
node --test tests/validate-template.test.mjs
bash tests/test-safety-guards.sh
bash tests/test-cancel-change-set.sh
```

### Create a non-executed AWS plan

```bash
bash scripts/deploy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --expected-account-id YOUR_12_DIGIT_AWS_ACCOUNT_ID \
  --plan
```

Review the returned change-set ARN and every planned resource action. Planning creates no VPC, subnet, route, endpoint or security-group resources, but an unexecuted new-stack plan leaves a placeholder that should be cancelled if abandoned.

### Execute the reviewed change set

```bash
bash scripts/deploy.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --expected-account-id YOUR_12_DIGIT_AWS_ACCOUNT_ID \
  --change-set-arn YOUR_CHANGE_SET_ARN \
  --confirm-change-set-arn YOUR_CHANGE_SET_ARN \
  --execute \
  --acknowledge-potential-charges
```

The optional alternative is to add `--with-web-server` to the planning command above, then carefully review the four extra resources, `EnableWebServer=true`, IAM role permissions, HTTP/HTTPS security rules, instance type, and regional cost. Do not execute until the exact plan and costs have been reviewed. The operator must type the full ARN at the interactive prompt.

### Verify live state

```bash
bash scripts/verify-deployment.sh \
  --stack-name aws-network-foundation-001-prod \
  --region "$AWS_REGION" \
  --expected-account-id YOUR_12_DIGIT_AWS_ACCOUNT_ID
```

### Cancel an abandoned change set

Use `scripts/cancel-change-set.sh` with the exact stack and ARN. Add `--execute` and `--confirm-change-set-arn YOUR_CHANGE_SET_ARN` only after verifying that this is the empty, unexecuted placeholder.

### Delete a temporary stack

Use `scripts/destroy.sh` only after explicit deletion approval, the exact expected account ID, the ownership tags and the exact stack-name prompt. It runs the residual audit after CloudFormation has completed.

## 10. What a PASS means

| Check | What PASS means | What it does not prove |
|---|---|---|
| JSON parsing | The template is syntactically valid JSON. | CloudFormation accepts all resource properties. |
| Bash syntax | Bash can parse the named scripts. | AWS commands will succeed. |
| Structural validator | The local template matches the coded architecture rules. | A real account has two suitable AZs or the stack deploys. |
| Node tests | The listed assertions pass against the template file. | Live AWS resources match the template. |
| Mock AWS tests | Approval and safety logic handles the simulated responses as expected. | The real AWS APIs behave exactly like the stubs. |
| GitHub Actions | The current commit passed the configured CI steps on GitHub-hosted Ubuntu. | AWS deployment or cleanup succeeded. |
| CloudFormation validate-template | AWS accepts the template's service-side structure in the chosen Region. | Resources were created. |
| Live verifier | Actual AWS objects match the network acceptance checks; if enabled, the EC2 server is Online in SSM and its HTTP page responds. | HTTPS, load, production application security, or the health of services outside the checked stack. |
| Cleanup audit | The inspected stack history and tagged regional inventory show no residual resources in the checks it performs. | The entire AWS account has zero billing. |

A release is not ready for acceptance until the evidence in `docs/acceptance-criteria.md` is collected and independently reviewed.
