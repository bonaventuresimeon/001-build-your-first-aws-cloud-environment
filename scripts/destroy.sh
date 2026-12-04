#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  cat <<'USAGE'
Usage:
  # Inspect deletion target only:
  bash scripts/destroy.sh --stack-name aws-network-foundation-001-prod --region us-east-1

  # Delete after explicit approval:
  bash scripts/destroy.sh --stack-name aws-network-foundation-001-prod --region us-east-1 \
    --execute --confirm-stack-name aws-network-foundation-001-prod \
    --expected-account-id 123456789012

Deletion requires an exact stack-name match, an exact account ID, --execute,
and interactive confirmation. The script waits for CloudFormation deletion.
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
command -v aws >/dev/null 2>&1 || { echo "ERROR: AWS CLI v2 is required." >&2; exit 1; }

echo "Deletion target: CloudFormation stack '$STACK_NAME' in '$REGION'."
if [[ "$EXECUTE" != "true" ]]; then
  echo "INSPECTION ONLY: no AWS deletion request will be sent."
  exit 0
fi

[[ "$CONFIRM_NAME" == "$STACK_NAME" ]] || {
  echo "ERROR: --confirm-stack-name must exactly match --stack-name." >&2; exit 2;
}
[[ "$EXPECTED_ACCOUNT_ID" =~ ^[0-9]{12}$ ]] || {
  echo "ERROR: --expected-account-id must be the 12-digit AWS account ID you reviewed." >&2; exit 2;
}
IDENTITY_JSON="$(aws sts get-caller-identity --output json --region "$REGION")"
ACTUAL_ACCOUNT_ID="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["Account"])' <<< "$IDENTITY_JSON")"
[[ "$ACTUAL_ACCOUNT_ID" == "$EXPECTED_ACCOUNT_ID" ]] || {
  echo "ERROR: authenticated AWS account does not match the reviewed account ID." >&2; exit 1;
}
echo "Authenticated AWS account verified. Principal details are not printed."

read -r -p "Type the exact stack name to confirm deletion: " typed_name
[[ "$typed_name" == "$STACK_NAME" ]] || {
  echo "Deletion cancelled: confirmation did not match." >&2; exit 1;
}

aws cloudformation delete-stack --stack-name "$STACK_NAME" --region "$REGION"
aws cloudformation wait stack-delete-complete --stack-name "$STACK_NAME" --region "$REGION"
echo "CloudFormation stack deletion completed. Inspect for residual resources and confirm billing impact separately."
