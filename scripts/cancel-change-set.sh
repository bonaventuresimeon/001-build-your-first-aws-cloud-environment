#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  cat <<'USAGE'
Usage:
  bash scripts/cancel-change-set.sh \
    --stack-name aws-network-foundation-001-prod \
    --region us-east-1 \
    --expected-account-id 123456789012 \
    --change-set-arn arn:aws:cloudformation:us-east-1:123456789012:changeSet/name/id \
    [--execute] \
    [--confirm-change-set-arn arn:aws:cloudformation:us-east-1:123456789012:changeSet/name/id]

Default mode is read-only. Execution removes only an unexecuted CREATE change set
and its REVIEW_IN_PROGRESS placeholder stack after exact operator confirmation.
It refuses deployed or updated stacks.
USAGE
}

STACK_NAME=""
REGION="${AWS_REGION:-${AWS_DEFAULT_REGION:-}}"
EXPECTED_ACCOUNT_ID=""
CHANGE_SET_ARN=""
CONFIRM_CHANGE_SET_ARN=""
EXECUTE="false"

while (($#)); do
  case "$1" in
    --stack-name) STACK_NAME="${2:?Missing value for --stack-name}"; shift 2 ;;
    --region) REGION="${2:?Missing value for --region}"; shift 2 ;;
    --expected-account-id) EXPECTED_ACCOUNT_ID="${2:?Missing value for --expected-account-id}"; shift 2 ;;
    --change-set-arn) CHANGE_SET_ARN="${2:?Missing value for --change-set-arn}"; shift 2 ;;
    --confirm-change-set-arn) CONFIRM_CHANGE_SET_ARN="${2:?Missing value for --confirm-change-set-arn}"; shift 2 ;;
    --execute) EXECUTE="true"; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "ERROR: Unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ "$STACK_NAME" =~ ^aws-network-foundation-001-[a-z0-9-]{1,80}$ ]] || {
  echo "ERROR: invalid release stack name." >&2
  exit 2
}
[[ -n "$REGION" ]] || { echo "ERROR: --region is required." >&2; exit 2; }
[[ "$EXPECTED_ACCOUNT_ID" =~ ^[0-9]{12}$ ]] || { echo "ERROR: expected AWS account ID must contain 12 digits." >&2; exit 2; }
[[ "$CHANGE_SET_ARN" =~ ^arn:aws[a-z-]*:cloudformation:[a-z0-9-]+:[0-9]{12}:changeSet/.+ ]] || {
  echo "ERROR: a full CloudFormation change-set ARN is required." >&2
  exit 2
}
[[ "$CONFIRM_CHANGE_SET_ARN" == "$CHANGE_SET_ARN" || "$EXECUTE" != "true" ]] || {
  echo "ERROR: --confirm-change-set-arn must exactly match --change-set-arn." >&2
  exit 2
}

echo "Cancellation target:"
echo "  Stack: $STACK_NAME"
echo "  Region: $REGION"
echo "  Change set: $CHANGE_SET_ARN"
if [[ "$EXECUTE" != "true" ]]; then
  echo "READ-ONLY PREFLIGHT: no AWS API calls, change sets deleted, or stacks removed."
  echo "Supply --execute and --confirm-change-set-arn with the exact full ARN to proceed."
  exit 0
fi

command -v aws >/dev/null 2>&1 || { echo "ERROR: AWS CLI v2 is required." >&2; exit 1; }
command -v python3 >/dev/null 2>&1 || { echo "ERROR: Python 3 is required." >&2; exit 1; }

IDENTITY_JSON="$(aws sts get-caller-identity --output json --region "$REGION")"
ACTUAL_ACCOUNT_ID="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["Account"])' <<<"$IDENTITY_JSON")"
[[ "$ACTUAL_ACCOUNT_ID" == "$EXPECTED_ACCOUNT_ID" ]] || {
  echo "ERROR: authenticated AWS account does not match the expected account." >&2
  exit 3
}

CHANGE_SET_JSON="$(aws cloudformation describe-change-set \
  --change-set-name "$CHANGE_SET_ARN" \
  --stack-name "$STACK_NAME" \
  --region "$REGION" \
  --include-property-values \
  --output json)"

STACK_JSON="$(aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" --output json)"

python3 - "$STACK_NAME" "$EXPECTED_ACCOUNT_ID" "$REGION" "$CHANGE_SET_ARN" <<'PY' <<<"$CHANGE_SET_JSON"
PY
