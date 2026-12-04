#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  cat <<'USAGE'
Usage:
  # Inspect target only:
  bash scripts/destroy.sh --stack-name aws-network-foundation-001-prod --region us-east-1

  # Delete after explicit approval:
  bash scripts/destroy.sh --stack-name aws-network-foundation-001-prod --region us-east-1 \
    --execute --confirm-stack-name aws-network-foundation-001-prod \
    --expected-account-id 123456789012

Deletion requires an exact stack-name match, exact account ID, ownership tag verification,
--execute, and interactive confirmation. The script waits for deletion and checks tagged
VPC resources for leftovers.
USAGE
}

STACK_NAME=""
REGION="${AWS_REGION:-${AWS_DEFAULT_REGION:-}}"
EXECUTE="false"
CONFIRM_NAME=""
EXPECTED_ACCOUNT_ID=""

while (($#)); do
  case "$1" in
    --stack-name) STACK_NAME="${2:?Missing value for --stack-name}"; shift 2 ;;
    --region) REGION="${2:?Missing value for --region}"; shift 2 ;;
    --execute) EXECUTE="true"; shift ;;
    --confirm-stack-name) CONFIRM_NAME="${2:?Missing value for --confirm-stack-name}"; shift 2 ;;
    --expected-account-id) EXPECTED_ACCOUNT_ID="${2:?Missing value for --expected-account-id}"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "ERROR: Unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ "$STACK_NAME" =~ ^aws-network-foundation-001-[a-z0-9-]{1,80}$ ]] || {
  echo "ERROR: stack name must begin aws-network-foundation-001-." >&2; exit 2;
}
[[ -n "$REGION" ]] || { echo "ERROR: pass --region or set AWS_REGION." >&2; exit 2; }

echo "Deletion target: CloudFormation stack '$STACK_NAME' in '$REGION'."
if [[ "$EXECUTE" != "true" ]]; then
  echo "INSPECTION ONLY: no AWS CLI calls and no deletion request will be sent."
  exit 0
fi

[[ "$CONFIRM_NAME" == "$STACK_NAME" ]] || {
  echo "ERROR: --confirm-stack-name must exactly match --stack-name." >&2; exit 2;
}
[[ "$EXPECTED_ACCOUNT_ID" =~ ^[0-9]{12}$ ]] || {
  echo "ERROR: --expected-account-id must be the 12-digit AWS account ID you reviewed." >&2; exit 2;
}
command -v aws >/dev/null 2>&1 || { echo "ERROR: AWS CLI v2 is required for deletion." >&2; exit 1; }
command -v python3 >/dev/null 2>&1 || { echo "ERROR: Python 3 is required." >&2; exit 1; }

IDENTITY_JSON="$(aws sts get-caller-identity --output json --region "$REGION")"
ACTUAL_ACCOUNT_ID="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["Account"])' <<< "$IDENTITY_JSON")"
[[ "$ACTUAL_ACCOUNT_ID" == "$EXPECTED_ACCOUNT_ID" ]] || {
  echo "ERROR: authenticated AWS account does not match the reviewed account ID." >&2; exit 1;
}
echo "Authenticated AWS account verified. Principal details are not printed."

STACK_JSON="$(aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" --output json)"
printf '%s' "$STACK_JSON" | python3 -c '
import json, sys
name, account, region = sys.argv[1:]
data = json.load(sys.stdin)
stacks = data.get("Stacks", [])
if len(stacks) != 1:
    raise SystemExit("ERROR: expected exactly one stack.")
stack = stacks[0]
tags = {item.get("Key"): item.get("Value") for item in stack.get("Tags", [])}
if stack.get("StackName") != name:
    raise SystemExit("ERROR: stack name does not match.")
if tags.get("PortfolioId") != "001" or tags.get("ReleaseId") != "aws-network-foundation-001":
    raise SystemExit("ERROR: stack ownership tags do not match this release.")
stack_id = stack.get("StackId", "")
if f":{region}:{account}:stack/" not in stack_id:
    raise SystemExit("ERROR: stack account or Region does not match.")
print("PASS: stack identity and release ownership verified.")
' "$STACK_NAME" "$EXPECTED_ACCOUNT_ID" "$REGION"

read -r -p "Type the exact stack name to confirm deletion: " typed_name
[[ "$typed_name" == "$STACK_NAME" ]] || {
  echo "Deletion cancelled: confirmation did not match." >&2; exit 1;
}

aws cloudformation delete-stack --stack-name "$STACK_NAME" --region "$REGION"
aws cloudformation wait stack-delete-complete --stack-name "$STACK_NAME" --region "$REGION"

if DELETE_CHECK="$(aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" 2>&1)"; then
  echo "ERROR: stack still exists after deletion waiter." >&2; exit 1
elif ! grep -qi "does not exist" <<< "$DELETE_CHECK"; then
  echo "ERROR: unable to verify stack absence: $DELETE_CHECK" >&2; exit 1
fi

LEFTOVER_COUNT=0
for resource in vpcs internet-gateways subnets route-tables vpc-endpoints security-groups; do
  case "$resource" in
    vpcs) count="$(aws ec2 describe-vpcs --filters Name=tag:ReleaseId,Values=aws-network-foundation-001 --query 'length(Vpcs)' --output text --region "$REGION")" ;;
    internet-gateways) count="$(aws ec2 describe-internet-gateways --filters Name=tag:ReleaseId,Values=aws-network-foundation-001 --query 'length(InternetGateways)' --output text --region "$REGION")" ;;
    subnets) count="$(aws ec2 describe-subnets --filters Name=tag:ReleaseId,Values=aws-network-foundation-001 --query 'length(Subnets)' --output text --region "$REGION")" ;;
    route-tables) count="$(aws ec2 describe-route-tables --filters Name=tag:ReleaseId,Values=aws-network-foundation-001 --query 'length(RouteTables)' --output text --region "$REGION")" ;;
    vpc-endpoints) count="$(aws ec2 describe-vpc-endpoints --filters Name=tag:ReleaseId,Values=aws-network-foundation-001 --query 'length(VpcEndpoints)' --output text --region "$REGION")" ;;
    security-groups) count="$(aws ec2 describe-security-groups --filters Name=tag:ReleaseId,Values=aws-network-foundation-001 --query 'length(SecurityGroups)' --output text --region "$REGION")" ;;
  esac
  [[ "$count" =~ ^[0-9]+$ ]] || { echo "ERROR: unable to verify residual $resource." >&2; exit 1; }
  if ((count > 0)); then
    echo "WARNING: $count tagged $resource remain after stack deletion."
    ((LEFTOVER_COUNT+=count))
  fi
done

if ((LEFTOVER_COUNT > 0)); then
  echo "ERROR: tagged resources remain. Inspect ownership and remove only after approval." >&2
  exit 1
fi

echo "PASS: stack is absent and no resources carrying this release identifier remain in the selected Region."
echo "Review billing data after AWS reporting has updated; this check does not certify account-wide zero billing."
