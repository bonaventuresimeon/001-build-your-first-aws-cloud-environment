#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "\${BASH_SOURCE[0]}")/.." && pwd)"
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
  printf '%s\n' "123456789012"
elif [[ "$1 $2" == "cloudformation describe-stacks" ]]; then
  printf '%s\n' '[{"Key":"PortfolioSequence","Value":"001"}]'
fi
MOCK_AWS
chmod +x "$TMP_DIR/bin/aws"
export PATH="$TMP_DIR/bin:$PATH"

# A local preflight must not call AWS.
bash "$ROOT_DIR/scripts/deploy.sh" --stack-name portfolio-001-test --region us-east-1 >/dev/null
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: local preflight called AWS." >&2; exit 1; }

# Execution is blocked before any API call unless cost acknowledgement is explicit.
if bash "$ROOT_DIR/scripts/deploy.sh" --stack-name portfolio-001-test --region us-east-1 --expected-account-id 123456789012 --execute >/dev/null 2>&1; then
  echo "FAIL: deployment proceeded without cost acknowledgement." >&2
  exit 1
fi
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: unacknowledged deployment called AWS." >&2; exit 1; }

# Execution is blocked before any API call unless the expected account is supplied.
if bash "$ROOT_DIR/scripts/deploy.sh" --stack-name portfolio-001-test --region us-east-1 --execute --acknowledge-potential-charges >/dev/null 2>&1; then
  echo "FAIL: deployment proceeded without expected account ID." >&2
  exit 1
fi
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: missing account ID triggered AWS calls." >&2; exit 1; }

# Account mismatch may call STS for identity, but must never call CloudFormation.
if bash "$ROOT_DIR/scripts/deploy.sh" --stack-name portfolio-001-test --region us-east-1 --expected-account-id 999999999999 --execute --acknowledge-potential-charges >/dev/null 2>&1; then
  echo "FAIL: deployment accepted a mismatched account." >&2
  exit 1
fi
! grep -q "cloudformation" "$AWS_CALL_LOG" || { echo "FAIL: account mismatch reached CloudFormation." >&2; exit 1; }

# Correct account and explicit acknowledgement allow provider validation and deployment.
: > "$AWS_CALL_LOG"
bash "$ROOT_DIR/scripts/deploy.sh" --stack-name portfolio-001-test --region us-east-1 --expected-account-id 123456789012 --execute --acknowledge-potential-charges >/dev/null
grep -q -- "cloudformation validate-template" "$AWS_CALL_LOG"
grep -q -- "cloudformation deploy" "$AWS_CALL_LOG"
! grep -q -- "cloudformation delete-stack" "$AWS_CALL_LOG"

# Teardown preflight and wrong stack confirmation must not call AWS.
: > "$AWS_CALL_LOG"
bash "$ROOT_DIR/scripts/destroy.sh" --stack-name portfolio-001-test --region us-east-1 >/dev/null
if bash "$ROOT_DIR/scripts/destroy.sh" --stack-name portfolio-001-test --region us-east-1 --execute --confirm-stack-name portfolio-001-wrong --expected-account-id 123456789012 >/dev/null 2>&1; then
  echo "FAIL: teardown accepted a mismatched stack name." >&2
  exit 1
fi
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: teardown preflight or mismatched name called AWS." >&2; exit 1; }

# Even with CLI arguments and account match, interactive mismatch must prevent deletion.
if printf '%s\n' "wrong-stack-name" | bash "$ROOT_DIR/scripts/destroy.sh" \
  --stack-name portfolio-001-test \
  --region us-east-1 \
  --expected-account-id 123456789012 \
  --execute \
  --confirm-stack-name portfolio-001-test >/dev/null 2>&1; then
  echo "FAIL: teardown accepted a mismatched interactive confirmation." >&2
  exit 1
fi
! grep -q -- "cloudformation delete-stack" "$AWS_CALL_LOG" || { echo "FAIL: interactive mismatch triggered deletion." >&2; exit 1; }

echo "PASS: local-only preflight, cost acknowledgement, account match, deployment gate, and teardown confirmations."
