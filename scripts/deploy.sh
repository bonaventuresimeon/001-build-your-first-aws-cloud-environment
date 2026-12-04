#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  cat <<'USAGE'
Usage:
  # Local validation only; no AWS API calls:
  bash scripts/deploy.sh --stack-name aws-network-foundation-001-prod --region us-east-1

  # Validate in AWS and create a non-executed change set:
  bash scripts/deploy.sh --stack-name aws-network-foundation-001-prod --region us-east-1 \
    --plan --expected-account-id 123456789012

  # Execute that exact, reviewed change set:
  bash scripts/deploy.sh --stack-name aws-network-foundation-001-prod --region us-east-1 \
    --execute --acknowledge-potential-charges --expected-account-id 123456789012 \
    --change-set-arn arn:aws:cloudformation:us-east-1:123456789012:changeSet/name/id

Default mode performs local validation only. --plan validates the template and creates a
non-executed change set. --execute verifies and executes the exact supplied change-set ARN.
No credentials are accepted as command-line values.
USAGE
}

STACK_NAME=""
REGION="${AWS_REGION:-${AWS_DEFAULT_REGION:-}}"
PLAN="false"
EXECUTE="false"
ACKNOWLEDGE="false"
EXPECTED_ACCOUNT_ID=""
CHANGE_SET_ARN=""

while (($#)); do
  case "$1" in
    --stack-name) STACK_NAME="${2:?Missing value for --stack-name}"; shift 2 ;;
    --region) REGION="${2:?Missing value for --region}"; shift 2 ;;
    --plan) PLAN="true"; shift ;;
    --execute) EXECUTE="true"; shift ;;
    --acknowledge-potential-charges) ACKNOWLEDGE="true"; shift ;;
    --expected-account-id) EXPECTED_ACCOUNT_ID="${2:?Missing value for --expected-account-id}"; shift 2 ;;
    --change-set-arn) CHANGE_SET_ARN="${2:?Missing value for --change-set-arn}"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "ERROR: Unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ "$STACK_NAME" =~ ^aws-network-foundation-001-[a-z0-9-]{1,80}$ ]] || {
  echo "ERROR: stack name must begin aws-network-foundation-001-." >&2; exit 2;
}
[[ -n "$REGION" ]] || { echo "ERROR: pass --region or set AWS_REGION." >&2; exit 2; }
[[ "$PLAN" != "true" || "$EXECUTE" != "true" ]] || {
  echo "ERROR: --plan and --execute are separate operations." >&2; exit 2;
}
[[ "$PLAN" != "true" || -z "$CHANGE_SET_ARN" ]] || {
  echo "ERROR: do not pass --change-set-arn while creating a plan." >&2; exit 2;
}
[[ "$EXECUTE" != "true" || "$ACKNOWLEDGE" == "true" ]] || {
  echo "ERROR: --acknowledge-potential-charges is required for execution." >&2; exit 2;
}
[[ "$EXECUTE" != "true" || "$CHANGE_SET_ARN" =~ ^arn:[a-z0-9-]+:cloudformation:[a-z0-9-]+:[0-9]{12}:changeSet/.+ ]] || {
  echo "ERROR: --change-set-arn must be a complete CloudFormation change-set ARN." >&2; exit 2;
}
if [[ "$PLAN" == "true" || "$EXECUTE" == "true" ]]; then
  [[ "$EXPECTED_ACCOUNT_ID" =~ ^[0-9]{12}$ ]] || {
    echo "ERROR: --expected-account-id must be the 12-digit AWS account ID you reviewed." >&2; exit 2;
  }
fi

command -v python3 >/dev/null 2>&1 || { echo "ERROR: Python 3 is required." >&2; exit 1; }
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEMPLATE="$ROOT_DIR/infra/network-baseline.json"
[[ -f "$TEMPLATE" ]] || { echo "ERROR: CloudFormation template not found: $TEMPLATE" >&2; exit 1; }

python3 - "$TEMPLATE" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as handle:
    template = json.load(handle)
resources = template.get("Resources", {})
required = {
    "VPC", "InternetGateway", "AttachInternetGateway",
    "PublicSubnetAzA", "PublicSubnetAzB", "PrivateSubnetAzA", "PrivateSubnetAzB",
    "PublicRouteTable", "PublicDefaultRoute",
    "PrivateRouteTableAzA", "PrivateRouteTableAzB",
    "PrivateS3Endpoint", "WorkloadSecurityGroup"
}
missing = sorted(required - resources.keys())
if missing:
    raise SystemExit("ERROR: required resources missing: " + ", ".join(missing))
for name in ("PublicSubnetAzA", "PublicSubnetAzB", "PrivateSubnetAzA", "PrivateSubnetAzB"):
    if resources[name]["Properties"].get("MapPublicIpOnLaunch") is not False:
        raise SystemExit("ERROR: " + name + " must not auto-assign public IPv4 addresses.")
sg = resources["WorkloadSecurityGroup"]["Properties"]
if sg.get("SecurityGroupIngress") != [] or sg.get("SecurityGroupEgress") != []:
    raise SystemExit("ERROR: workload security group must deny ingress and egress by default.")
endpoint = resources["PrivateS3Endpoint"]["Properties"]
if set(x["Ref"] for x in endpoint["RouteTableIds"]) != {"PrivateRouteTableAzA", "PrivateRouteTableAzB"}:
    raise SystemExit("ERROR: S3 gateway endpoint must attach to both private route tables.")
print(f"PASS: CloudFormation JSON parsed; {len(resources)} resources; two-AZ network; private S3 routing; default-deny workload security group.")
PY

echo "AWS network foundation release configuration"
echo "  Stack: $STACK_NAME"
echo "  Region: $REGION"
echo "  Compute resources: none"
echo "  NAT Gateway: none"
echo "  Load balancers: none"
echo "  Paid interface endpoints: none"
echo "  Template: $TEMPLATE"

if [[ "$PLAN" == "false" && "$EXECUTE" == "false" ]]; then
  echo "LOCAL VALIDATION ONLY: no AWS CLI calls and no resources created."
  echo "Use --plan --expected-account-id to create a CloudFormation change set for review."
  exit 0
fi

command -v aws >/dev/null 2>&1 || { echo "ERROR: AWS CLI v2 is required for AWS operations." >&2; exit 1; }
IDENTITY_JSON="$(aws sts get-caller-identity --output json --region "$REGION")"
ACTUAL_ACCOUNT_ID="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["Account"])' <<< "$IDENTITY_JSON")"
[[ "$ACTUAL_ACCOUNT_ID" == "$EXPECTED_ACCOUNT_ID" ]] || {
  echo "ERROR: authenticated AWS account does not match the explicitly reviewed account ID." >&2; exit 1;
}
echo "Authenticated AWS account verified. Principal details are not printed."

AZ_COUNT="$(aws ec2 describe-availability-zones --filters Name=state,Values=available --query 'length(AvailabilityZones)' --output text --region "$REGION")"
[[ "$AZ_COUNT" =~ ^[0-9]+$ && "$AZ_COUNT" -ge 2 ]] || {
  echo "ERROR: the selected Region must expose at least two available Availability Zones to this account." >&2; exit 1;
}
echo "Availability Zone preflight passed: $AZ_COUNT zones available."

if [[ "$PLAN" == "true" ]]; then
  aws cloudformation validate-template --template-body "file://$TEMPLATE" --region "$REGION"
  aws cloudformation deploy \
    --template-file "$TEMPLATE" \
    --stack-name "$STACK_NAME" \
    --region "$REGION" \
    --no-execute-changeset \
    --tags PortfolioId=001 PortfolioSequence=001 ReleaseId=aws-network-foundation-001 ManagedBy=CloudFormation Environment=foundation
  echo "Change set created but NOT executed. Retrieve its ARN with list-change-sets and review it with describe-change-set."
  exit 0
fi

CHANGE_SET_JSON="$(aws cloudformation describe-change-set \
  --change-set-name "$CHANGE_SET_ARN" \
  --stack-name "$STACK_NAME" \
  --region "$REGION" \
  --output json)"
CHANGE_SET_TYPE="$(printf '%s' "$CHANGE_SET_JSON" | python3 -c '
import json, sys
expected_stack, expected_account, expected_region = sys.argv[1:]
change_set = json.load(sys.stdin)
change_set_arn = change_set.get("ChangeSetId", "")
stack_arn = change_set.get("StackId", "")
checks = [
    (change_set.get("StackName") == expected_stack, "stack name mismatch"),
    (change_set.get("Status") == "CREATE_COMPLETE", "change set is not CREATE_COMPLETE"),
    (change_set.get("ExecutionStatus") == "AVAILABLE", "change set is not AVAILABLE for execution"),
    (f":{expected_region}:{expected_account}:changeSet/" in change_set_arn, "change set ARN account or Region mismatch"),
    (f":{expected_region}:{expected_account}:stack/" in stack_arn, "stack ARN account or Region mismatch")
]
for passed, message in checks:
    if not passed:
        raise SystemExit("ERROR: " + message)
kind = change_set.get("ChangeSetType")
if kind not in ("CREATE", "UPDATE"):
    raise SystemExit("ERROR: unsupported change set type")
print(kind)
' "$STACK_NAME" "$EXPECTED_ACCOUNT_ID" "$REGION")"

echo "Executing the exact reviewed $CHANGE_SET_TYPE change set."
aws cloudformation execute-change-set \
  --change-set-name "$CHANGE_SET_ARN" \
  --stack-name "$STACK_NAME" \
  --region "$REGION"

if [[ "$CHANGE_SET_TYPE" == "CREATE" ]]; then
  aws cloudformation wait stack-create-complete --stack-name "$STACK_NAME" --region "$REGION"
else
  aws cloudformation wait stack-update-complete --stack-name "$STACK_NAME" --region "$REGION"
fi

echo "CloudFormation operation completed. Verify stack outputs, routes, endpoint associations, and security-group rules."
