#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  cat <<'USAGE'
Usage:
  bash scripts/destroy.sh --stack-name portfolio-001-network --region us-east-1 [--execute] [--confirm-stack-name portfolio-001-network]

Without --execute, this script only displays the deletion target.
A real deletion requires --execute AND an exact --confirm-stack-name match.
USAGE
}

STACK_NAME=""
REGION="${AWS_REGION:-${AWS_DEFAULT_REGION:-}}"
EXECUTE="false"
CONFIRM_NAME=""

while (($#)); do
  case "$1" in
    --stack-name) STACK_NAME="${2:?Missing value for --stack-name}"; shift 2 ;;
    --region) REGION="${2:?Missing value for --region}"; shift 2 ;;
    --execute) EXECUTE="true"; shift ;;
    --confirm-stack-name) CONFIRM_NAME="${2:?Missing value for --confirm-stack-name}"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "ERROR: Unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ "$STACK_NAME" =~ ^portfolio-001-[a-z0-9-]{1,96}$ ]] || { echo "ERROR: valid --stack-name beginning portfolio-001- is required." >&2; exit 2; }
[[ -n "$REGION" ]] || { echo "ERROR: pass --region or set AWS_REGION." >&2; exit 2; }
command -v aws >/dev/null 2>&1 || { echo "ERROR: AWS CLI v2 is required." >&2; exit 1; }

echo "Deletion target: CloudFormation stack '$STACK_NAME' in '$REGION'."
if [[ "$EXECUTE" != "true" ]]; then
  echo "DRY RUN ONLY: no resources will be deleted."
  echo "To proceed, add --execute --confirm-stack-name '$STACK_NAME'."
  exit 0
fi

[[ "$CONFIRM_NAME" == "$STACK_NAME" ]] || { echo "ERROR: --confirm-stack-name must exactly match --stack-name." >&2; exit 2; }
IDENTITY="$(aws sts get-caller-identity --query Arn --output text --region "$REGION")"
[[ -n "$IDENTITY" && "$IDENTITY" != "None" ]] || { echo "ERROR: AWS identity check failed." >&2; exit 1; }
echo "Authenticated AWS identity: $IDENTITY"
read -r -p "Type the exact stack name to confirm deletion: " typed_name
[[ "$typed_name" == "$STACK_NAME" ]] || { echo "Deletion cancelled: confirmation did not match." >&2; exit 1; }

aws cloudformation delete-stack --stack-name "$STACK_NAME" --region "$REGION"
aws cloudformation wait stack-delete-complete --stack-name "$STACK_NAME" --region "$REGION"
echo "Stack deletion completed. Independently inspect the account for leftover billable resources."
