#!/usr/bin/env bash
# PURPOSE: delete the specifically named AWS network stack after verifying account
# identity and release ownership, then run a read-only residual-resource audit.
# WHY: temporary infrastructure needs a controlled removal path to prevent resources
# and possible usage charges from being left behind after validation.
# DEFAULT MODE: prints the deletion target only. EXECUTION MODE: verifies account,
# release tags, explicit flags, CLI name confirmation and interactive confirmation.
# SIDE EFFECTS: sends a permanent CloudFormation delete-stack request.
# Do not use for an enduring network with active application dependencies.
set -Eeuo pipefail

usage() {
  cat <<'USAGE'
Usage:
  bash scripts/destroy.sh --stack-name aws-network-foundation-001-prod --region us-east-1 [--expected-account-id 123456789012] [--execute] [--confirm-stack-name aws-network-foundation-001-prod]

Without --execute, this displays the target and makes no AWS API calls.
A real deletion requires account verification, --execute, exact CLI confirmation,
and interactive confirmation. A read-only residual-resource audit follows deletion.
USAGE
}

STACK_NAME=""
REGION="${AWS_REGION:-${AWS_DEFAULT_REGION:-}}"
EXPECTED_ACCOUNT_ID=""
EXECUTE="false"
CONFIRM_NAME=""

while (($#)); do
  case "$1" in
    --stack-name) STACK_NAME="${2:?Missing value for --stack-name}"; shift 2 ;;
    --region) REGION="${2:?Missing value for --region}"; shift 2 ;;
    --expected-account-id) EXPECTED_ACCOUNT_ID="${2:?Missing value for --expected-account-id}"; shift 2 ;;
    --execute) EXECUTE="true"; shift ;;
    --confirm-stack-name) CONFIRM_NAME="${2:?Missing value for --confirm-stack-name}"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "ERROR: Unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ "$STACK_NAME" =~ ^aws-network-foundation-001-[a-z0-9-]{1,80}$ ]] || { echo "ERROR: valid --stack-name is required." >&2; exit 2; }
[[ -n "$REGION" ]] || { echo "ERROR: pass --region or set AWS_REGION." >&2; exit 2; }

echo "Deletion target: CloudFormation stack '$STACK_NAME' in '$REGION'."
# Default mode deliberately makes no AWS API calls and changes no infrastructure.
if [[ "$EXECUTE" != "true" ]]; then
  echo "PREFLIGHT ONLY: no AWS API calls and no resources deleted."
  echo "To proceed, supply --expected-account-id, --execute, and --confirm-stack-name '$STACK_NAME'."
  exit 0
fi

[[ "$CONFIRM_NAME" == "$STACK_NAME" ]] || {
  echo "ERROR: --confirm-stack-name must exactly match --stack-name." >&2
  exit 2
}
[[ "$EXPECTED_ACCOUNT_ID" =~ ^[0-9]{12}$ ]] || {
  echo "ERROR: a 12-digit --expected-account-id is required for deletion." >&2
  exit 2
}
command -v aws >/dev/null 2>&1 || { echo "ERROR: AWS CLI v2 is required." >&2; exit 1; }
command -v python3 >/dev/null 2>&1 || { echo "ERROR: Python 3 is required." >&2; exit 1; }

ACTUAL_ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text --region "$REGION")"
[[ "$ACTUAL_ACCOUNT_ID" == "$EXPECTED_ACCOUNT_ID" ]] || {
  echo "ERROR: authenticated AWS account does not match the expected account. No deletion was made." >&2
  exit 3
}
echo "Verified AWS account: $ACTUAL_ACCOUNT_ID"

# A matching name is not enough: check release ownership tags before deletion.
STACK_TAGS="$(aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" --query 'Stacks[0].Tags' --output json)"
python3 -c '
import json, sys
tags = json.load(sys.stdin)
required = {"PortfolioId": "001", "PortfolioSequence": "001", "ReleaseId": "aws-network-foundation-001"}
actual = {t.get("Key"): t.get("Value") for t in tags}
missing = [key for key, value in required.items() if actual.get(key) != value]
if missing:
    raise SystemExit("ERROR: stack is missing release ownership tags: " + ", ".join(missing))
' <<<"$STACK_TAGS" || {
  echo "Refusing to delete a stack not owned by this release sequence." >&2
  exit 4
}

echo "Verified PortfolioId, PortfolioSequence, and ReleaseId tags. The exact stack selected is '$STACK_NAME'."
read -r -p "Type the exact stack name to authorize deletion: " typed_name
[[ "$typed_name" == "$STACK_NAME" ]] || {
  echo "Deletion cancelled: confirmation did not match."
  exit 1
}

# DESTRUCTIVE BOUNDARY: all identity and operator confirmations have passed.
aws cloudformation delete-stack --stack-name "$STACK_NAME" --region "$REGION"
if ! aws cloudformation wait stack-delete-complete --stack-name "$STACK_NAME" --region "$REGION"; then
  echo "ERROR: CloudFormation deletion did not complete. Inspect stack events and retained resources." >&2
  exit 5
fi

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
echo "CloudFormation reports stack deletion complete. Starting read-only residual-resource audit."
# Stack deletion is not proof of full cleanup. Run the separate read-only residual audit.
bash "$ROOT_DIR/scripts/audit-cleanup.sh" \
  --stack-name "$STACK_NAME" \
  --region "$REGION" \
  --expected-account-id "$EXPECTED_ACCOUNT_ID"
