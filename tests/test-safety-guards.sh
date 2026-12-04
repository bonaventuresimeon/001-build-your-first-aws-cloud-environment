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
  if [[ "${MOCK_ACCOUNT_ID:-123456789012}" == "000000000000" ]]; then
    printf '{"Account":"000000000000","Arn":"arn:aws:iam::000000000000:role/test"}\n'
  else
    printf '{"Account":"123456789012","Arn":"arn:aws:iam::123456789012:role/test"}\n'
  fi
fi
if [[ "$1 $2" == "cloudformation deploy" ]]; then
  if [[ " $* " == *" --no-execute-changeset "* ]]; then
    printf '%s\n' "CHANGE_SET_CREATED_NOT_EXECUTED"
  else
    printf '%s\n' "DEPLOY_EXECUTED"
  fi
fi
MOCK_AWS
chmod +x "$TMP_DIR/bin/aws"
export PATH="$TMP_DIR/bin:$PATH"

bash "$ROOT_DIR/scripts/deploy.sh" --stack-name aws-network-foundation-001-test --region us-east-1 >/dev/null
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: local validation called AWS." >&2; exit 1; }

bash "$ROOT_DIR/scripts/deploy.sh" --stack-name aws-network-foundation-001-test --region us-east-1 --plan >/dev/null
grep -q -- "cloudformation deploy" "$AWS_CALL_LOG"
grep -q -- "--no-execute-changeset" "$AWS_CALL_LOG"
if grep -q -- "DEPLOY_EXECUTED" "$AWS_CALL_LOG"; then
  echo "FAIL: plan mode attempted to execute infrastructure." >&2; exit 1
fi

: > "$AWS_CALL_LOG"
if bash "$ROOT_DIR/scripts/deploy.sh" --stack-name aws-network-foundation-001-test --region us-east-1 --execute --expected-account-id 123456789012 >/dev/null 2>&1; then
  echo "FAIL: deployment proceeded without cost acknowledgement." >&2; exit 1
fi
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: unacknowledged deployment called AWS." >&2; exit 1; }

: > "$AWS_CALL_LOG"
if MOCK_ACCOUNT_ID=000000000000 bash "$ROOT_DIR/scripts/deploy.sh" --stack-name aws-network-foundation-001-test --region us-east-1 --execute --acknowledge-potential-charges --expected-account-id 123456789012 >/dev/null 2>&1; then
  echo "FAIL: deployment accepted an unexpected AWS account." >&2; exit 1
fi
grep -q -- "sts get-caller-identity" "$AWS_CALL_LOG"
if grep -q -- "cloudformation deploy" "$AWS_CALL_LOG"; then
  echo "FAIL: deployment proceeded in an unexpected AWS account." >&2; exit 1
fi

: > "$AWS_CALL_LOG"
bash "$ROOT_DIR/scripts/destroy.sh" --stack-name aws-network-foundation-001-test --region us-east-1 >/dev/null
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: deletion inspection sent AWS requests." >&2; exit 1; }

if bash "$ROOT_DIR/scripts/destroy.sh" --stack-name aws-network-foundation-001-test --region us-east-1 --execute --confirm-stack-name aws-network-foundation-001-wrong --expected-account-id 123456789012 >/dev/null 2>&1; then
  echo "FAIL: deletion accepted a mismatched stack name." >&2; exit 1
fi
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: invalid deletion confirmation called AWS." >&2; exit 1; }

echo "PASS: local-only mode, change-set plan mode, cost acknowledgement, account match, and deletion confirmation guards."
