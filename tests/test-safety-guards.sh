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
  printf '%s\n' "arn:aws:iam::123456789012:role/deployment-test"
fi
MOCK_AWS
chmod +x "$TMP_DIR/bin/aws"
export PATH="$TMP_DIR/bin:$PATH"

bash "$ROOT_DIR/scripts/deploy.sh" --stack-name portfolio-001-test --region us-east-1 >/dev/null
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: dry-run called AWS." >&2; exit 1; }

if bash "$ROOT_DIR/scripts/deploy.sh" --stack-name portfolio-001-test --region us-east-1 --execute >/dev/null 2>&1; then
  echo "FAIL: deployment proceeded without cost acknowledgement." >&2
  exit 1
fi
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: unacknowledged deployment called AWS." >&2; exit 1; }

bash "$ROOT_DIR/scripts/destroy.sh" --stack-name portfolio-001-test --region us-east-1 >/dev/null
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: teardown dry-run called AWS." >&2; exit 1; }

if bash "$ROOT_DIR/scripts/destroy.sh" --stack-name portfolio-001-test --region us-east-1 --execute --confirm-stack-name portfolio-001-wrong >/dev/null 2>&1; then
  echo "FAIL: teardown accepted a mismatched stack-name confirmation." >&2
  exit 1
fi
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: mismatched teardown confirmation called AWS." >&2; exit 1; }

bash "$ROOT_DIR/scripts/deploy.sh" --stack-name portfolio-001-test --region us-east-1 --execute --acknowledge-potential-charges >/dev/null
grep -q -- "cloudformation validate-template" "$AWS_CALL_LOG"
grep -q -- "cloudformation deploy" "$AWS_CALL_LOG"
grep -q -- "--capabilities CAPABILITY_IAM" "$AWS_CALL_LOG"

echo "PASS: dry-run, cost-acknowledgement, teardown confirmation, and IAM capability guards."
