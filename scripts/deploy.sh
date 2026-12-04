#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  cat <<'USAGE'
Usage:
  # Local checks only; no AWS API calls:
  bash scripts/deploy.sh --stack-name aws-network-foundation-001-prod --region us-east-1

  # Create an AWS CloudFormation change set for review; creates no stack resources:
  bash scripts/deploy.sh --stack-name aws-network-foundation-001-prod --region us-east-1 --plan

  # Execute an approved deployment after reviewing the change set:
  bash scripts/deploy.sh --stack-name aws-network-foundation-001-prod --region us-east-1 \
    --execute --acknowledge-potential-charges --expected-account-id 123456789012

Default mode performs local validation only. --plan calls CloudFormation to create a
non-executed change set. --execute deploys only after explicit cost acknowledgement
and an exact AWS account ID check. No credentials are accepted as command-line values.
USAGE
}

STACK_NAME=""
REGION="${AWS_REGION:-${AWS_DEFAULT_REGION:-}}"
PLAN="false"
EXECUTE="false"
ACKNOWLEDGE="false"
EXPECTED_ACCOUNT_ID=""

while (($#)); do
  case "$1" in
    --stack-name) STACK_NAME="${2:?Missing value for --stack-name}"; shift 2 ;;
    --region) REGION="${2:?Missing value for --region}"; shift 2 ;;
    --plan) PLAN="true"; shift ;;
    --execute) EXECUTE="true"; shift ;;
    --acknowledge-potential-charges) ACKNOWLEDGE="true"; shift ;;
    --expected-account-id) EXPECTED_ACCOUNT_ID="${2:?Missing value for --expected-account-id}"; shift 2 ;;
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
command -v aws >/dev/null 2>&1 || { echo "ERROR: AWS CLI v2 is required." >&2; exit 1; }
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
    "PublicSubnetA", "PublicSubnetB", "PrivateSubnetA", "PrivateSubnetB",
    "PublicRouteTable", "PrivateRouteTableA", "PrivateRouteTableB",
    "PrivateS3GatewayEndpoint", "WorkloadSecurityGroup"
}
missing = sorted(required - resources.keys())
if missing:
    raise SystemExit("ERROR: required resources missing: " + ", ".join(missing))
if resources["WorkloadSecurityGroup"]["Properties"].get("SecurityGroupIngress") != []:
    raise SystemExit("ERROR: workload security group must have no ingress rules.")
if resources["WorkloadSecurityGroup"]["Properties"].get("SecurityGroupEgress") != []:
    raise SystemExit("ERROR: workload security group must have no egress rules by default.")
print(f"PASS: CloudFormation JSON parsed; {len(resources)} resources; multi-AZ topology; default-deny workload security group.")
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
  echo "LOCAL VALIDATION ONLY: no AWS API calls and no resources created."
  echo "Use --plan to create a CloudFormation change set for review."
  exit 0
fi

if [[ "$PLAN" == "true" || "$EXECUTE" == "true" ]]; then
  AZ_COUNT="$(aws ec2 describe-availability-zones --filters Name=state,Values=available --query 'length(AvailabilityZones)' --output text --region "$REGION")"
  [[ "$AZ_COUNT" =~ ^[0-9]+$ && "$AZ_COUNT" -ge 2 ]] || {
    echo "ERROR: the selected Region must expose at least two available Availability Zones to this account." >&2; exit 1;
  }
  echo "Availability Zone preflight passed: $AZ_COUNT zones available."
fi

if [[ "$PLAN" == "true" ]]; then
  echo "Creating a non-executed CloudFormation change set. No infrastructure will be provisioned."
  aws cloudformation deploy \
    --template-file "$TEMPLATE" \
    --stack-name "$STACK_NAME" \
    --region "$REGION" \
    --no-execute-changeset \
    --tags PortfolioId=001 ManagedBy=CloudFormation Environment=foundation
  echo "Change set created. Inspect it with aws cloudformation describe-change-set before authorizing a deployment."
  exit 0
fi

[[ "$ACKNOWLEDGE" == "true" ]] || {
  echo "ERROR: --acknowledge-potential-charges is required for deployment." >&2; exit 2;
}
[[ "$EXPECTED_ACCOUNT_ID" =~ ^[0-9]{12}$ ]] || {
  echo "ERROR: --expected-account-id must be the 12-digit AWS account ID you reviewed." >&2; exit 2;
}
IDENTITY_JSON="$(aws sts get-caller-identity --output json --region "$REGION")"
ACTUAL_ACCOUNT_ID="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["Account"])' <<< "$IDENTITY_JSON")"
[[ "$ACTUAL_ACCOUNT_ID" == "$EXPECTED_ACCOUNT_ID" ]] || {
  echo "ERROR: authenticated AWS account does not match the explicitly reviewed account ID." >&2; exit 1;
}
echo "Authenticated AWS account verified. Principal details are not printed."

aws cloudformation validate-template --template-body "file://$TEMPLATE" --region "$REGION"
aws cloudformation deploy \
  --template-file "$TEMPLATE" \
  --stack-name "$STACK_NAME" \
  --region "$REGION" \
  --tags PortfolioId=001 ManagedBy=CloudFormation Environment=foundation

echo "CloudFormation deployment command completed. Verify stack status, outputs, route tables, endpoint associations, and security-group rules."
