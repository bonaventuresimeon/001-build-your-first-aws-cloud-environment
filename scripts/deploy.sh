#!/usr/bin/env bash
# PURPOSE: validate the AWS network template, create a review-only CloudFormation
# change set, or execute one exact change set after explicit operator approval.
# WHY: one repeatable, account-scoped path is safer than manually copying cloud commands.
# MODES: default = local-only validation; --plan = create a non-executed change set;
# --execute = execute only the exact previously reviewed CREATE change set.
# INPUTS: stack name, Region, expected account ID, optional change-set ARN and approvals.
# SIDE EFFECTS: --plan creates a CloudFormation placeholder/change set; --execute
# creates live network resources and may incur AWS usage charges.
# SAFETY: verifies account, Region, release tags, exact resource set and typed ARN.
# Read docs/implementation-guide.md before running any AWS-changing command.
set -Eeuo pipefail

usage() {
  cat <<'USAGE'
Local validation only (no AWS API calls):
  bash scripts/deploy.sh --stack-name aws-network-foundation-001-prod --region us-east-1

Create an AWS-validated, non-executed change set:
  bash scripts/deploy.sh --stack-name aws-network-foundation-001-prod --region us-east-1 \
    --plan --expected-account-id 123456789012

Execute the exact reviewed CREATE change set:
  bash scripts/deploy.sh --stack-name aws-network-foundation-001-prod --region us-east-1 \
    --execute --expected-account-id 123456789012 \
    --change-set-arn arn:aws:cloudformation:us-east-1:123456789012:changeSet/name/id \
    --confirm-change-set-arn arn:aws:cloudformation:us-east-1:123456789012:changeSet/name/id \
    --acknowledge-potential-charges

--plan creates a change set but does not create or update infrastructure.
--with-web-server is valid only with --plan and adds an optional EC2 web server.
--execute only executes a previously created and inspected CREATE change set.
USAGE
}

# These variables hold operator input; empty values are rejected before AWS is called.
STACK_NAME=""
REGION="${AWS_REGION:-${AWS_DEFAULT_REGION:-}}"
PLAN="false"
EXECUTE="false"
ACKNOWLEDGE="false"
WITH_WEB_SERVER="false"
EXPECTED_ACCOUNT_ID=""
CHANGE_SET_ARN=""
CONFIRM_CHANGE_SET_ARN=""

# Parse named options so command order is flexible and unknown options are rejected.
while (($#)); do
  case "$1" in
    --stack-name) STACK_NAME="${2:?Missing value for --stack-name}"; shift 2 ;;
    --region) REGION="${2:?Missing value for --region}"; shift 2 ;;
    --plan) PLAN="true"; shift ;;
    --execute) EXECUTE="true"; shift ;;
    --acknowledge-potential-charges) ACKNOWLEDGE="true"; shift ;;
    --with-web-server) WITH_WEB_SERVER="true"; shift ;;
    --expected-account-id) EXPECTED_ACCOUNT_ID="${2:?Missing value for --expected-account-id}"; shift 2 ;;
    --change-set-arn) CHANGE_SET_ARN="${2:?Missing value for --change-set-arn}"; shift 2 ;;
    --confirm-change-set-arn) CONFIRM_CHANGE_SET_ARN="${2:?Missing value for --confirm-change-set-arn}"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "ERROR: Unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ "$STACK_NAME" =~ ^aws-network-foundation-001-[a-z0-9-]{1,80}$ ]] || {
  echo "ERROR: stack name must begin aws-network-foundation-001-." >&2
  exit 2
}
[[ -n "$REGION" ]] || { echo "ERROR: pass --region or set AWS_REGION." >&2; exit 2; }
[[ "$PLAN" != "true" || "$EXECUTE" != "true" ]] || {
  echo "ERROR: --plan and --execute are separate operations." >&2
  exit 2
}

# PLAN MODE: discover account-visible Availability Zones, validate with AWS,
  # and create a change set without executing resource changes.
  if [[ "$WITH_WEB_SERVER" == "true" && "$PLAN" != "true" ]]; then
  echo "ERROR: --with-web-server is a planning option; use it with --plan, then review the change set." >&2
  exit 2
fi
if [[ "$PLAN" == "true" ]]; then
  [[ -z "$CHANGE_SET_ARN" && -z "$CONFIRM_CHANGE_SET_ARN" ]] || {
    echo "ERROR: do not pass change-set ARN arguments with --plan." >&2
    exit 2
  }
fi
if [[ "$EXECUTE" == "true" ]]; then
  [[ "$ACKNOWLEDGE" == "true" ]] || {
    echo "ERROR: --acknowledge-potential-charges is required for execution." >&2
    exit 2
  }
  [[ "$CHANGE_SET_ARN" =~ ^arn:[a-z0-9-]+:cloudformation:[a-z0-9-]+:[0-9]{12}:changeSet/.+ ]] || {
    echo "ERROR: --change-set-arn must be a complete CloudFormation change-set ARN." >&2
    exit 2
  }
  [[ "$CONFIRM_CHANGE_SET_ARN" == "$CHANGE_SET_ARN" ]] || {
    echo "ERROR: --confirm-change-set-arn must exactly match --change-set-arn." >&2
    exit 2
  }
fi
if [[ "$PLAN" == "true" || "$EXECUTE" == "true" ]]; then
  [[ "$EXPECTED_ACCOUNT_ID" =~ ^[0-9]{12}$ ]] || {
    echo "ERROR: --expected-account-id must be the 12-digit AWS account ID you reviewed." >&2
    exit 2
  }
fi

command -v python3 >/dev/null 2>&1 || { echo "ERROR: Python 3 is required." >&2; exit 1; }
command -v node >/dev/null 2>&1 || { echo "ERROR: Node.js is required." >&2; exit 1; }
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEMPLATE="$ROOT_DIR/infra/network-baseline.json"
[[ -f "$TEMPLATE" ]] || { echo "ERROR: CloudFormation template not found: $TEMPLATE" >&2; exit 1; }

# Run local structural checks before making any provider API call.
node "$ROOT_DIR/scripts/validate-template.mjs"

echo "AWS network foundation release configuration"
echo "  Stack: $STACK_NAME"
echo "  Region: $REGION"
if [[ "$WITH_WEB_SERVER" == "true" ]]; then
  echo "  Optional compute: one Amazon Linux 2023 EC2 web server (enabled for this plan)"
  echo "  Administration: Systems Manager Session Manager; no inbound SSH"
  echo "  Public web access: HTTP port 80"
  echo "  Potential costs: EC2, encrypted EBS root volume, and public IPv4 usage"
else
  echo "  Compute resources: disabled (default)"
  echo "  Optional web server: not included in this plan"
fi
echo "  NAT Gateway: none"
echo "  Load balancers: none"
echo "  Paid interface endpoints: none"
echo "  Template: $TEMPLATE"

# Default mode stops here: it reads local files and does not contact AWS.
if [[ "$PLAN" == "false" && "$EXECUTE" == "false" ]]; then
  echo "LOCAL VALIDATION ONLY: no AWS CLI calls and no resources created."
  echo "Use --plan --expected-account-id to create a CloudFormation change set for review."
  exit 0
fi

command -v aws >/dev/null 2>&1 || { echo "ERROR: AWS CLI v2 is required for AWS operations." >&2; exit 1; }
IDENTITY_JSON="$(aws sts get-caller-identity --output json --region "$REGION")"
ACTUAL_ACCOUNT_ID="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["Account"])' <<<"$IDENTITY_JSON")"
[[ "$ACTUAL_ACCOUNT_ID" == "$EXPECTED_ACCOUNT_ID" ]] || {
  echo "ERROR: authenticated AWS account does not match the explicitly reviewed account ID." >&2
  exit 3
}
echo "Authenticated AWS account verified. Principal details are not printed."

if [[ "$PLAN" == "true" ]]; then
  AVAILABLE_ZONES_JSON="$(aws ec2 describe-availability-zones \
    --filters Name=state,Values=available Name=zone-type,Values=availability-zone \
    --region "$REGION" \
    --output json)"
  mapfile -t AVAILABLE_ZONES < <(python3 -c '
import json, sys
data = json.load(sys.stdin)
zones = sorted({
    item["ZoneName"]
    for item in data.get("AvailabilityZones", [])
    if item.get("State") == "available"
       and item.get("ZoneType", "availability-zone") == "availability-zone"
       and item.get("ZoneName")
})
for zone in zones:
    print(zone)
' <<<"$AVAILABLE_ZONES_JSON")
  if (("${#AVAILABLE_ZONES[@]}" < 2)); then
    echo "ERROR: this account and Region do not expose two available Availability Zones." >&2
    exit 4
  fi
  AZ_A="${AVAILABLE_ZONES[0]}"
  AZ_B="${AVAILABLE_ZONES[1]}"
  echo "Selected account-visible Availability Zones:"
  echo "  Availability Zone A: $AZ_A"
  echo "  Availability Zone B: $AZ_B"
  echo "The change set will record these exact parameter values."

  aws cloudformation validate-template \
    --template-body "file://$TEMPLATE" \
    --region "$REGION"

  PARAMETER_OVERRIDES=("AvailabilityZoneA=$AZ_A" "AvailabilityZoneB=$AZ_B")
  if [[ "$WITH_WEB_SERVER" == "true" ]]; then
    PARAMETER_OVERRIDES+=("EnableWebServer=true")
  fi

  aws cloudformation deploy \
    --template-file "$TEMPLATE" \
    --stack-name "$STACK_NAME" \
    --region "$REGION" \
    --capabilities CAPABILITY_IAM \
    --parameter-overrides "${PARAMETER_OVERRIDES[@]}" \
    --no-execute-changeset \
    --tags PortfolioId=001 PortfolioSequence=001 ReleaseId=aws-network-foundation-001 ManagedBy=CloudFormation Environment=foundation

  CHANGE_SETS_JSON="$(aws cloudformation list-change-sets --stack-name "$STACK_NAME" --region "$REGION" --output json)"
  CHANGE_SET_ARN="$(python3 -c '
import json, sys
items = [
    item for item in json.load(sys.stdin).get("Summaries", [])
    if item.get("Status") == "CREATE_COMPLETE"
       and item.get("ExecutionStatus") == "AVAILABLE"
       and item.get("ChangeSetId")
]
if not items:
    raise SystemExit("ERROR: no available CREATE_COMPLETE change set was returned.")
items.sort(key=lambda item: item.get("CreationTime", ""))
print(items[-1]["ChangeSetId"])
' <<<"$CHANGE_SETS_JSON")"

  echo "CHANGE SET CREATED — NOT EXECUTED"
  echo "Change set ARN: $CHANGE_SET_ARN"
  echo "Review the full change set, including property values:"
  aws cloudformation describe-change-set \
    --change-set-name "$CHANGE_SET_ARN" \
    --stack-name "$STACK_NAME" \
    --region "$REGION" \
    --include-property-values \
    --output json
  echo "No infrastructure resources have been created by this plan."
  echo "Execution requires a separate explicit command after the complete change set has been reviewed."
  exit 0
fi

# EXECUTION MODE: inspect the exact supplied change-set ARN before considering execution.
CHANGE_SET_JSON="$(aws cloudformation describe-change-set \
  --change-set-name "$CHANGE_SET_ARN" \
  --stack-name "$STACK_NAME" \
  --region "$REGION" \
  --include-property-values \
  --output json)"

STACK_JSON="$(aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" --output json)"
python3 -c '
import json, sys
data = json.load(sys.stdin)
stacks = data.get("Stacks", [])
if len(stacks) != 1 or stacks[0].get("StackStatus") != "REVIEW_IN_PROGRESS":
    raise SystemExit("ERROR: target stack is not the expected unexecuted REVIEW_IN_PROGRESS placeholder.")
tags = {item.get("Key"): item.get("Value") for item in stacks[0].get("Tags", [])}
for key, value in {
    "PortfolioId": "001",
    "PortfolioSequence": "001",
    "ReleaseId": "aws-network-foundation-001"
}.items():
    if tags.get(key) != value:
        raise SystemExit("ERROR: target stack is missing required ownership tag " + key)
' <<<"$STACK_JSON"

CHANGE_SET_TYPE="$(python3 -c '
import json, sys
expected_stack, expected_account, expected_region, expected_change_set_arn = sys.argv[1:]
change_set = json.load(sys.stdin)
change_set_arn = change_set.get("ChangeSetId", "")
stack_arn = change_set.get("StackId", "")
checks = [
    (change_set.get("StackName") == expected_stack, "stack name mismatch"),
    (change_set_arn == expected_change_set_arn, "the described change set is not the exact ARN supplied for execution"),
    (change_set.get("Status") == "CREATE_COMPLETE", "change set is not CREATE_COMPLETE"),
    (change_set.get("ExecutionStatus") == "AVAILABLE", "change set is not AVAILABLE for execution"),
    (change_set.get("ChangeSetType") == "CREATE", "only initial CREATE change sets are accepted by this release"),
    (f":{expected_region}:{expected_account}:changeSet/" in change_set_arn, "change set ARN account or Region mismatch"),
    (f":{expected_region}:{expected_account}:stack/" in stack_arn, "stack ARN account or Region mismatch")
]
for passed, message in checks:
    if not passed:
        raise SystemExit("ERROR: " + message)

tags = {item.get("Key"): item.get("Value") for item in change_set.get("Tags", [])}
for key, value in {
    "PortfolioId": "001",
    "PortfolioSequence": "001",
    "ReleaseId": "aws-network-foundation-001"
}.items():
    if tags.get(key) != value:
        raise SystemExit("ERROR: change set is missing the required " + key + " ownership tag")

expected_base = {
    "VPC": "AWS::EC2::VPC",
    "PublicSubnetAzA": "AWS::EC2::Subnet",
    "PublicSubnetAzB": "AWS::EC2::Subnet",
    "PrivateSubnetAzA": "AWS::EC2::Subnet",
    "PrivateSubnetAzB": "AWS::EC2::Subnet",
    "InternetGateway": "AWS::EC2::InternetGateway",
    "AttachInternetGateway": "AWS::EC2::VPCGatewayAttachment",
    "PublicRouteTable": "AWS::EC2::RouteTable",
    "PublicDefaultRoute": "AWS::EC2::Route",
    "PublicSubnetAzAAssociation": "AWS::EC2::SubnetRouteTableAssociation",
    "PublicSubnetAzBAssociation": "AWS::EC2::SubnetRouteTableAssociation",
    "PrivateRouteTableAzA": "AWS::EC2::RouteTable",
    "PrivateRouteTableAzB": "AWS::EC2::RouteTable",
    "PrivateSubnetAzAAssociation": "AWS::EC2::SubnetRouteTableAssociation",
    "PrivateSubnetAzBAssociation": "AWS::EC2::SubnetRouteTableAssociation",
    "PrivateS3Endpoint": "AWS::EC2::VPCEndpoint",
    "WorkloadSecurityGroup": "AWS::EC2::SecurityGroup"
}
expected_web = {
    "WebServerSecurityGroup": "AWS::EC2::SecurityGroup",
    "WebServerRole": "AWS::IAM::Role",
    "WebServerInstanceProfile": "AWS::IAM::InstanceProfile",
    "WebServerInstance": "AWS::EC2::Instance"
}
changes = change_set.get("Changes", [])
actual = {}
for change in changes:
    if change.get("Type") != "Resource":
        raise SystemExit("ERROR: non-resource change detected")
    item = change.get("ResourceChange", {})
    logical_id = item.get("LogicalResourceId")
    if not logical_id or logical_id in actual:
        raise SystemExit("ERROR: missing or duplicate logical resource ID in change set")
    actual[logical_id] = item
actual_names = set(actual)
base_names = set(expected_base)
web_names = set(expected_web)
if actual_names not in (base_names, base_names | web_names):
    raise SystemExit("ERROR: change set must contain exactly the 17-resource network base, optionally plus all 4 web-server resources")
expected = expected_base | (expected_web if actual_names == base_names | web_names else {})
for logical_id, resource_type in expected.items():
    item = actual[logical_id]
    if item.get("ResourceType") != resource_type:
        raise SystemExit("ERROR: unexpected resource type for " + logical_id)
    if item.get("Action") != "Add":
        raise SystemExit("ERROR: initial release must only ADD resources; unexpected action on " + logical_id)
    if item.get("Replacement") == "True":
        raise SystemExit("ERROR: unexpected replacement action on " + logical_id)

parameters = {item.get("ParameterKey"): item.get("ParameterValue") for item in change_set.get("Parameters", [])}
az_a, az_b = parameters.get("AvailabilityZoneA"), parameters.get("AvailabilityZoneB")
if not az_a or not az_b or az_a == az_b:
    raise SystemExit("ERROR: change set does not contain two distinct Availability Zone parameters")
enable_web_server = parameters.get("EnableWebServer", "false").lower()
if enable_web_server not in ("true", "false"):
    raise SystemExit("ERROR: EnableWebServer parameter is not true or false")
if (enable_web_server == "true") != (actual_names == base_names | web_names):
    raise SystemExit("ERROR: optional web server parameter does not match the four conditional resource changes")
if enable_web_server == "true" and parameters.get("WebServerInstanceType", "t3.micro") not in ("t3.micro", "t3.small"):
    raise SystemExit("ERROR: optional web server instance type is outside the approved low-cost allowlist")

print("CREATE")
' "$STACK_NAME" "$EXPECTED_ACCOUNT_ID" "$REGION" "$CHANGE_SET_ARN" <<<"$CHANGE_SET_JSON")"

if [[ "$CHANGE_SET_TYPE" == "CREATE" ]]; then
  echo "The change set passed structural execution checks for the two-AZ base environment and any explicitly approved optional web-server resources."
fi
echo "Review its ARN and resource actions before authorizing it:"
echo "$CHANGE_SET_ARN"
# Require a second, interactive confirmation of the complete ARN before the destructive boundary.
read -r -p "Type the full change-set ARN to authorize execution: " typed_change_set
[[ "$typed_change_set" == "$CHANGE_SET_ARN" ]] || {
  echo "Execution cancelled: typed change-set ARN did not match."
  exit 5
}

echo "Executing the reviewed $CHANGE_SET_TYPE change set."
aws cloudformation execute-change-set \
  --change-set-name "$CHANGE_SET_ARN" \
  --stack-name "$STACK_NAME" \
  --region "$REGION"

aws cloudformation wait stack-create-complete --stack-name "$STACK_NAME" --region "$REGION"
STACK_STATUS="$(aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" --query 'Stacks[0].StackStatus' --output text)"
[[ "$STACK_STATUS" == "CREATE_COMPLETE" ]] || {
  echo "ERROR: expected CREATE_COMPLETE, received $STACK_STATUS." >&2
  exit 6
}
echo "PASS: stack reached CREATE_COMPLETE. Run scripts/verify-deployment.sh to validate live resource state."
