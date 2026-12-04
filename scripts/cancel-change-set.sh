#!/usr/bin/env bash
# PURPOSE: remove an abandoned, unexecuted CloudFormation CREATE change set and
# its empty REVIEW_IN_PROGRESS placeholder stack.
# WHY: --no-execute-changeset can leave a stack placeholder behind even though
# no VPC resources were deployed. This script removes that unused planning state.
# DEFAULT MODE: read-only preflight. EXECUTION MODE: account/tag/status checks,
# empty-resource check, exact ARN confirmation, then deletion in the safe order.
# SIDE EFFECTS: --execute deletes a pending change set and its empty stack placeholder.
# It refuses deployed stacks, stacks with resources, and plans not owned by this release.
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

# Store the intended target independently so the script can validate it before AWS access.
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
# Safe default: show the target and exit before making any AWS API calls.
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

# Read the provider's change-set record. The script verifies the returned ARN,
# stack, account, Region, type, state and release tags rather than trusting input alone.
CHANGE_SET_JSON="$(aws cloudformation describe-change-set \
  --change-set-name "$CHANGE_SET_ARN" \
  --stack-name "$STACK_NAME" \
  --region "$REGION" \
  --include-property-values \
  --output json)"

STACK_JSON="$(aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" --output json)"

python3 -c '
import json, sys
expected_stack, expected_account, expected_region, expected_arn = sys.argv[1:]
data = json.load(sys.stdin)
checks = [
    (data.get("StackName") == expected_stack, "change set stack name mismatch"),
    (data.get("ChangeSetId") == expected_arn, "change set ARN mismatch"),
    (data.get("Status") in ("CREATE_COMPLETE", "FAILED"), "change set is not a complete or failed, unexecuted plan"),
    (data.get("ExecutionStatus") in ("AVAILABLE", "UNAVAILABLE"), "change set is not an unexecuted plan"),
    (data.get("ChangeSetType") == "CREATE", "only initial CREATE change sets can be cancelled by this command"),
    (f":{expected_region}:{expected_account}:changeSet/" in data.get("ChangeSetId", ""), "change set account or Region mismatch"),
    (f":{expected_region}:{expected_account}:stack/" in data.get("StackId", ""), "change set stack account or Region mismatch")
]
for ok, message in checks:
    if not ok:
        raise SystemExit("ERROR: " + message)
required_tags = {
    "PortfolioId": "001",
    "PortfolioSequence": "001",
    "ReleaseId": "aws-network-foundation-001"
}
tags = {item.get("Key"): item.get("Value") for item in data.get("Tags", [])}
for key, value in required_tags.items():
    if tags.get(key) != value:
        raise SystemExit("ERROR: change set is missing required ownership tag " + key)
' "$STACK_NAME" "$EXPECTED_ACCOUNT_ID" "$REGION" "$CHANGE_SET_ARN" <<<"$CHANGE_SET_JSON"

python3 -c '
import json, sys
expected_account, expected_region, expected_stack = sys.argv[1:]
data = json.load(sys.stdin)
items = data.get("Stacks", [])
if len(items) != 1:
    raise SystemExit("ERROR: CloudFormation did not return exactly one target stack.")
stack = items[0]
if stack.get("StackStatus") != "REVIEW_IN_PROGRESS":
    raise SystemExit("ERROR: target stack is not an unexecuted REVIEW_IN_PROGRESS placeholder.")
if f":{expected_region}:{expected_account}:stack/" not in stack.get("StackId", ""):
    raise SystemExit("ERROR: target stack account or Region mismatch.")
tags = {item.get("Key"): item.get("Value") for item in stack.get("Tags", [])}
for key, value in {
    "PortfolioId": "001",
    "PortfolioSequence": "001",
    "ReleaseId": "aws-network-foundation-001"
}.items():
    if tags.get(key) != value:
        raise SystemExit("ERROR: target stack is missing required ownership tag " + key)
' "$EXPECTED_ACCOUNT_ID" "$REGION" "$STACK_NAME" <<<"$STACK_JSON"

CHANGE_SETS_JSON="$(aws cloudformation list-change-sets --stack-name "$STACK_NAME" --region "$REGION" --output json)"
python3 -c '
import json, sys
expected = sys.argv[1]
items = [
    item for item in json.load(sys.stdin).get("Summaries", [])
    if item.get("Status") not in ("DELETE_COMPLETE", "DELETE_FAILED")
]
if len(items) != 1 or items[0].get("ChangeSetId") != expected:
    raise SystemExit("ERROR: stack has multiple or unexpected change sets. Review them manually before cancellation.")
' "$CHANGE_SET_ARN" <<<"$CHANGE_SETS_JSON"

# A new-stack placeholder should have no resource records. If any are present,
# stop rather than risk deleting real deployed resources.
STACK_RESOURCES="$(aws cloudformation list-stack-resources --stack-name "$STACK_NAME" --region "$REGION" --output json)"
python3 -c '
import json, sys
items = json.load(sys.stdin).get("StackResourceSummaries", [])
if items:
    raise SystemExit("ERROR: placeholder stack unexpectedly has resource records; refusing automatic deletion.")
' <<<"$STACK_RESOURCES"

echo "Verified account, release tags, CREATE change set, REVIEW_IN_PROGRESS placeholder, and zero stack resources."
echo "This operation deletes the pending change set and the associated empty CloudFormation stack placeholder."
read -r -p "Type the full change-set ARN to authorize cancellation: " typed_arn
[[ "$typed_arn" == "$CHANGE_SET_ARN" ]] || {
  echo "Cancellation aborted: typed ARN did not match."
  exit 5
}

# Delete the unused change set first; only then remove the empty stack placeholder.
aws cloudformation delete-change-set \
  --change-set-name "$CHANGE_SET_ARN" \
  --stack-name "$STACK_NAME" \
  --region "$REGION"

aws cloudformation delete-stack --stack-name "$STACK_NAME" --region "$REGION"
aws cloudformation wait stack-delete-complete --stack-name "$STACK_NAME" --region "$REGION"

DELETED_STACKS_JSON="$(aws cloudformation list-stacks --stack-status-filter DELETE_COMPLETE --region "$REGION" --output json)"
python3 -c '
import json, sys
name, expected_region, expected_account = sys.argv[1:]
items = json.load(sys.stdin).get("StackSummaries", [])
matches = [
    item for item in items
    if item.get("StackName") == name
       and item.get("StackStatus") == "DELETE_COMPLETE"
       and (":" + expected_region + ":" + expected_account + ":stack/") in item.get("StackId", "")
]
if not matches:
    raise SystemExit("ERROR: deleted placeholder stack was not found in DELETE_COMPLETE state.")
print("PASS: empty CloudFormation placeholder stack reached DELETE_COMPLETE.")
' "$STACK_NAME" "$REGION" "$EXPECTED_ACCOUNT_ID" <<<"$DELETED_STACKS_JSON"

echo "PASS: unexecuted change set and its empty stack placeholder have been removed."
