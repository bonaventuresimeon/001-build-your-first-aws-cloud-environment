#!/usr/bin/env bash
# PURPOSE: test safe removal of a pending CloudFormation change set and empty placeholder.
# WHY: cancelling a plan must never delete a deployed stack or a stack containing resources.
# METHOD: a fake aws executable returns controlled identity, stack, change-set and resource data.
# SIDE EFFECTS: only a fake CLI and temporary files are used; no real AWS APIs are called.
# LIMIT: these tests verify guard logic, not real CloudFormation behavior.
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
export AWS_CALL_LOG="$TMP_DIR/aws-calls.log"
export MOCK_AWS_ACCOUNT="123456789012"
export MOCK_DELETE_STACK_FILE="$TMP_DIR/deleted-stack"
mkdir -p "$TMP_DIR/bin"
: > "$AWS_CALL_LOG"

# Simulate the pending plan and record operation order with a temporary fake AWS CLI.
# This makes the test repeatable and prevents access to a real AWS account.
cat > "$TMP_DIR/bin/aws" <<'MOCK_AWS'
#!/usr/bin/env bash
set -Eeuo pipefail
printf '%s\n' "$*" >> "$AWS_CALL_LOG"

case "$1 $2" in
  "sts get-caller-identity")
    printf '{"Account":"%s"}\n' "$MOCK_AWS_ACCOUNT"
    ;;
  "cloudformation describe-change-set")
    cat <<'JSON'
{
  "ChangeSetId":"arn:aws:cloudformation:us-east-1:123456789012:changeSet/network-plan/abc123",
  "StackId":"arn:aws:cloudformation:us-east-1:123456789012:stack/aws-network-foundation-001-test/def456",
  "StackName":"aws-network-foundation-001-test",
  "Status":"CREATE_COMPLETE",
  "ExecutionStatus":"AVAILABLE",
  "ChangeSetType":"CREATE",
  "Tags":[
    {"Key":"PortfolioId","Value":"001"},
    {"Key":"PortfolioSequence","Value":"001"},
    {"Key":"ReleaseId","Value":"aws-network-foundation-001"}
  ]
}
JSON
    ;;
  "cloudformation describe-stacks")
    cat <<'JSON'
{
  "Stacks":[{
    "StackId":"arn:aws:cloudformation:us-east-1:123456789012:stack/aws-network-foundation-001-test/def456",
    "StackName":"aws-network-foundation-001-test",
    "StackStatus":"REVIEW_IN_PROGRESS",
    "Tags":[
      {"Key":"PortfolioId","Value":"001"},
      {"Key":"PortfolioSequence","Value":"001"},
      {"Key":"ReleaseId","Value":"aws-network-foundation-001"}
    ]
  }]
}
JSON
    ;;
  "cloudformation list-change-sets")
    cat <<'JSON'
{"Summaries":[{
  "ChangeSetId":"arn:aws:cloudformation:us-east-1:123456789012:changeSet/network-plan/abc123",
  "Status":"CREATE_COMPLETE",
  "ExecutionStatus":"AVAILABLE"
}]}
JSON
    ;;
  "cloudformation list-stack-resources")
    printf '%s\n' '{"StackResourceSummaries":[]}'
    ;;
  "cloudformation delete-change-set")
    printf 'mocked change set deletion\n'
    ;;
  "cloudformation delete-stack")
    : > "$MOCK_DELETE_STACK_FILE"
    printf 'mocked empty-stack deletion\n'
    ;;
  "cloudformation wait")
    [[ -f "$MOCK_DELETE_STACK_FILE" ]] || {
      echo "stack placeholder delete was not requested" >&2
      exit 90
    }
    printf 'mocked deletion waiter success\n'
    ;;
  "cloudformation list-stacks")
    [[ -f "$MOCK_DELETE_STACK_FILE" ]] || {
      echo "stack placeholder deletion has not been requested" >&2
      exit 91
    }
    cat <<'JSON'
{"StackSummaries":[{
  "StackId":"arn:aws:cloudformation:us-east-1:123456789012:stack/aws-network-foundation-001-test/def456",
  "StackName":"aws-network-foundation-001-test",
  "StackStatus":"DELETE_COMPLETE"
}]}
JSON
    ;;
  *)
    echo "Unexpected AWS mock call: $*" >&2
    exit 92
    ;;
esac
MOCK_AWS
chmod +x "$TMP_DIR/bin/aws"
export PATH="$TMP_DIR/bin:$PATH"

STACK="aws-network-foundation-001-test"
REGION="us-east-1"
ACCOUNT="123456789012"
ARN="arn:aws:cloudformation:us-east-1:123456789012:changeSet/network-plan/abc123"

# Prove that merely inspecting the cancellation target makes no AWS API calls.
# Read-only preflight is local-only.
bash "$ROOT_DIR/scripts/cancel-change-set.sh" \
  --stack-name "$STACK" \
  --region "$REGION" \
  --expected-account-id "$ACCOUNT" \
  --change-set-arn "$ARN" >/dev/null
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: cancellation preflight called AWS." >&2; exit 1; }

# A missing or mismatched exact ARN confirmation must fail before AWS access.
if bash "$ROOT_DIR/scripts/cancel-change-set.sh" \
  --stack-name "$STACK" --region "$REGION" --expected-account-id "$ACCOUNT" \
  --change-set-arn "$ARN" --execute >/dev/null 2>&1; then
  echo "FAIL: cancellation proceeded without exact ARN confirmation." >&2
  exit 1
fi
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: missing ARN confirmation called AWS." >&2; exit 1; }

# Interactive mismatch can inspect the target but cannot delete the change set or stack.
if printf '%s\n' "wrong-arn" | bash "$ROOT_DIR/scripts/cancel-change-set.sh" \
  --stack-name "$STACK" --region "$REGION" --expected-account-id "$ACCOUNT" \
  --change-set-arn "$ARN" --confirm-change-set-arn "$ARN" --execute >/dev/null 2>&1; then
  echo "FAIL: cancellation accepted an interactive ARN mismatch." >&2
  exit 1
fi
! grep -q "delete-change-set\|delete-stack" "$AWS_CALL_LOG" || {
  echo "FAIL: interactive mismatch triggered deletion." >&2; exit 1;
}

# Success path: verify that the change set is removed before the empty placeholder stack.
# Exact confirmation removes only the unexecuted plan and its empty REVIEW_IN_PROGRESS stack.
: > "$AWS_CALL_LOG"
rm -f "$MOCK_DELETE_STACK_FILE"
printf '%s\n' "$ARN" | bash "$ROOT_DIR/scripts/cancel-change-set.sh" \
  --stack-name "$STACK" --region "$REGION" --expected-account-id "$ACCOUNT" \
  --change-set-arn "$ARN" --confirm-change-set-arn "$ARN" --execute >/dev/null
grep -q "cloudformation delete-change-set" "$AWS_CALL_LOG"
grep -q "cloudformation delete-stack" "$AWS_CALL_LOG"
grep -q "cloudformation wait stack-delete-complete" "$AWS_CALL_LOG"
grep -q "cloudformation list-stacks" "$AWS_CALL_LOG"
CHANGE_LINE="$(grep -n "cloudformation delete-change-set" "$AWS_CALL_LOG" | cut -d: -f1)"
STACK_LINE="$(grep -n "cloudformation delete-stack" "$AWS_CALL_LOG" | cut -d: -f1)"
((CHANGE_LINE < STACK_LINE)) || { echo "FAIL: placeholder stack deletion ran before the change set was removed." >&2; exit 1; }

echo "PASS: cancellation preflight, exact ARN confirmation, REVIEW_IN_PROGRESS ownership, change-set removal, and placeholder stack cleanup."
