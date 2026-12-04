#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
export AWS_CALL_LOG="$TMP_DIR/aws-calls.log"
mkdir -p "$TMP_DIR/bin"
: > "$AWS_CALL_LOG"

cat > "$TMP_DIR/bin/aws" <<'MOCK_AWS'
#!/usr/bin/env bash
set -Eeuo pipefail
printf '%s\n' "$*" >> "$AWS_CALL_LOG"
if [[ "$1 $2" == "sts get-caller-identity" ]]; then
  printf '{"Account":"%s","Arn":"arn:aws:iam::%s:role/test"}\n' "${MOCK_ACCOUNT_ID:-123456789012}" "${MOCK_ACCOUNT_ID:-123456789012}"
elif [[ "$1 $2" == "ec2 describe-availability-zones" ]]; then
  printf '%s\n' "2"
elif [[ "$1 $2" == "cloudformation describe-change-set" ]]; then
  printf '{"StackName":"aws-network-foundation-001-test","StackId":"arn:aws:cloudformation:us-east-1:123456789012:stack/aws-network-foundation-001-test/stack-id","ChangeSetId":"arn:aws:cloudformation:us-east-1:123456789012:changeSet/reviewed/changeset-id","Status":"CREATE_COMPLETE","ExecutionStatus":"AVAILABLE","ChangeSetType":"CREATE"}\n'
elif [[ "$1 $2" == "cloudformation deploy" ]]; then
  if [[ " $* " == *" --no-execute-changeset "* ]]; then
    printf '%s\n' "PLAN_ONLY" >> "$AWS_CALL_LOG"
  else
    printf '%s\n' "DEPLOY_EXECUTED" >> "$AWS_CALL_LOG"
  fi
fi
MOCK_AWS
chmod +x "$TMP_DIR/bin/aws"
export PATH="$TMP_DIR/bin:$PATH"

STACK="aws-network-foundation-001-test"
ARN="arn:aws:cloudformation:us-east-1:123456789012:changeSet/reviewed/changeset-id"

bash "$ROOT_DIR/scripts/deploy.sh" --stack-name "$STACK" --region us-east-1 >/dev/null
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: local validation called AWS." >&2; exit 1; }

bash "$ROOT_DIR/scripts/deploy.sh" --stack-name "$STACK" --region us-east-1 --plan --expected-account-id 123456789012 >/dev/null
grep -q -- "cloudformation deploy" "$AWS_CALL_LOG"
grep -q -- "no-execute-changeset" "$AWS_CALL_LOG"
grep -q -- "ReleaseId=aws-network-foundation-001" "$AWS_CALL_LOG"
grep -q -- "PLAN_ONLY" "$AWS_CALL_LOG"
if grep -q -- "DEPLOY_EXECUTED" "$AWS_CALL_LOG"; then
  echo "FAIL: plan mode attempted to execute infrastructure." >&2; exit 1
fi

: > "$AWS_CALL_LOG"
if bash "$ROOT_DIR/scripts/deploy.sh" --stack-name "$STACK" --region us-east-1 --execute --expected-account-id 123456789012 --change-set-arn "$ARN" >/dev/null 2>&1; then
  echo "FAIL: execution proceeded without cost acknowledgement." >&2; exit 1
fi
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: unacknowledged execution called AWS." >&2; exit 1; }

: > "$AWS_CALL_LOG"
if MOCK_ACCOUNT_ID=000000000000 bash "$ROOT_DIR/scripts/deploy.sh" --stack-name "$STACK" --region us-east-1 --execute --acknowledge-potential-charges --expected-account-id 123456789012 --change-set-arn "$ARN" >/dev/null 2>&1; then
  echo "FAIL: execution accepted an unexpected AWS account." >&2; exit 1
fi
grep -q -- "sts get-caller-identity" "$AWS_CALL_LOG"
if grep -q -- "cloudformation execute-change-set" "$AWS_CALL_LOG"; then
  echo "FAIL: change set executed in an unexpected AWS account." >&2; exit 1
fi

: > "$AWS_CALL_LOG"
bash "$ROOT_DIR/scripts/deploy.sh" --stack-name "$STACK" --region us-east-1 --execute --acknowledge-potential-charges --expected-account-id 123456789012 --change-set-arn "$ARN" >/dev/null
grep -q -- "cloudformation describe-change-set" "$AWS_CALL_LOG"
grep -q -- "cloudformation execute-change-set" "$AWS_CALL_LOG"
grep -q -- "$ARN" "$AWS_CALL_LOG"
grep -q -- "stack-create-complete" "$AWS_CALL_LOG"

: > "$AWS_CALL_LOG"
bash "$ROOT_DIR/scripts/destroy.sh" --stack-name "$STACK" --region us-east-1 >/dev/null
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: deletion inspection sent AWS requests." >&2; exit 1; }

if bash "$ROOT_DIR/scripts/destroy.sh" --stack-name "$STACK" --region us-east-1 --execute --confirm-stack-name aws-network-foundation-001-wrong --expected-account-id 123456789012 >/dev/null 2>&1; then
  echo "FAIL: deletion accepted a mismatched stack name." >&2; exit 1
fi
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: invalid deletion confirmation called AWS." >&2; exit 1; }

echo "PASS: local-only mode, change-set planning, exact reviewed change-set execution, cost acknowledgement, account match, and deletion confirmation."
