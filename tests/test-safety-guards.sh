#!/usr/bin/env bash
# PURPOSE: prove that deployment approval and account-scope gates work as intended.
# WHY: a regression must not allow accidental AWS changes or deletion.
# METHOD: place a fake aws executable first in PATH and record every call it receives.
# The fake CLI returns controlled responses; it never contacts AWS.
# COVERAGE: local-only mode, account/charge acknowledgement, AZ planning,
# non-executed change-set review, exact ARN approval and execution checks.
# LIMIT: mocked responses do not prove real AWS service behavior or availability.
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
export AWS_CALL_LOG="$TMP_DIR/aws-calls.log"
mkdir -p "$TMP_DIR/bin"
: > "$AWS_CALL_LOG"

# Create a temporary AWS CLI substitute. The system under test calls this
# program instead of the real CLI, allowing every attempted API call to be inspected.
cat > "$TMP_DIR/bin/aws" <<'MOCK_AWS'
#!/usr/bin/env bash
set -Eeuo pipefail
printf '%s\n' "$*" >> "$AWS_CALL_LOG"

case "$1 $2" in
  "sts get-caller-identity")
    printf '{"Account":"%s"}\n' "${MOCK_AWS_ACCOUNT:-123456789012}"
    ;;
  "ec2 describe-availability-zones")
    cat <<'JSON'
{"AvailabilityZones":[
  {"ZoneName":"us-east-1b","ZoneType":"availability-zone","State":"available"},
  {"ZoneName":"us-east-1a","ZoneType":"availability-zone","State":"available"},
  {"ZoneName":"us-east-1c","ZoneType":"availability-zone","State":"unavailable"},
  {"ZoneName":"us-east-1-wl1-bos-wlz-1","ZoneType":"wavelength-zone","State":"available"}
]}
JSON
    ;;
  "cloudformation validate-template")
    printf '{"Parameters":[]}\n'
    ;;
  "cloudformation deploy")
    printf 'mocked change set creation (not executed)\n'
    ;;
  "cloudformation list-change-sets")
    cat <<'JSON'
{"Summaries":[
  {
    "ChangeSetId":"arn:aws:cloudformation:us-east-1:123456789012:changeSet/network-plan/abc123",
    "Status":"CREATE_COMPLETE",
    "ExecutionStatus":"AVAILABLE",
    "CreationTime":"2026-12-04T00:00:00Z"
  }
]}
JSON
    ;;
  "cloudformation describe-change-set")
    python3 - <<'PY'
import json, os
types = {
  "VPC":"AWS::EC2::VPC",
  "PublicSubnetAzA":"AWS::EC2::Subnet",
  "PublicSubnetAzB":"AWS::EC2::Subnet",
  "PrivateSubnetAzA":"AWS::EC2::Subnet",
  "PrivateSubnetAzB":"AWS::EC2::Subnet",
  "InternetGateway":"AWS::EC2::InternetGateway",
  "AttachInternetGateway":"AWS::EC2::VPCGatewayAttachment",
  "PublicRouteTable":"AWS::EC2::RouteTable",
  "PublicDefaultRoute":"AWS::EC2::Route",
  "PublicSubnetAzAAssociation":"AWS::EC2::SubnetRouteTableAssociation",
  "PublicSubnetAzBAssociation":"AWS::EC2::SubnetRouteTableAssociation",
  "PrivateRouteTableAzA":"AWS::EC2::RouteTable",
  "PrivateRouteTableAzB":"AWS::EC2::RouteTable",
  "PrivateSubnetAzAAssociation":"AWS::EC2::SubnetRouteTableAssociation",
  "PrivateSubnetAzBAssociation":"AWS::EC2::SubnetRouteTableAssociation",
  "PrivateS3Endpoint":"AWS::EC2::VPCEndpoint",
  "WorkloadSecurityGroup":"AWS::EC2::SecurityGroup"
}
if os.environ.get("MOCK_WITH_WEBSERVER") == "true":
  types.update({
    "WebServerSecurityGroup":"AWS::EC2::SecurityGroup",
    "WebServerRole":"AWS::IAM::Role",
    "WebServerInstanceProfile":"AWS::IAM::InstanceProfile",
    "WebServerInstance":"AWS::EC2::Instance"
  })
changes = [
  {"Type":"Resource","ResourceChange":{
    "LogicalResourceId":name,"ResourceType":kind,"Action":"Add","Replacement":"False"
  }} for name,kind in types.items()
]
tags = [
  {"Key":"PortfolioId","Value":"001"},
  {"Key":"PortfolioSequence","Value":"001"},
  {"Key":"ReleaseId","Value":"aws-network-foundation-001"}
]
if os.environ.get("MOCK_INVALID_CHANGE_SET_TAGS") == "true":
  tags = [x for x in tags if x["Key"] != "ReleaseId"]
print(json.dumps({
  "ChangeSetId":"arn:aws:cloudformation:us-east-1:123456789012:changeSet/network-plan/abc123",
  "StackId":"arn:aws:cloudformation:us-east-1:123456789012:stack/aws-network-foundation-001-test/def456",
  "StackName":"aws-network-foundation-001-test",
  "Status":"CREATE_COMPLETE",
  "ExecutionStatus":"AVAILABLE",
  "ChangeSetType":"CREATE",
  "Tags":tags,
  "Parameters":[
    {"ParameterKey":"AvailabilityZoneA","ParameterValue":"us-east-1a"},
    {"ParameterKey":"AvailabilityZoneB","ParameterValue":"us-east-1b"}
  ] + ([] if os.environ.get("MOCK_WITH_WEBSERVER") != "true" else [
    {"ParameterKey":"EnableWebServer","ParameterValue":"true"},
    {"ParameterKey":"WebServerInstanceType","ParameterValue":"t3.micro"}
  ]),
  "Changes":changes
}))
PY
    ;;
  "cloudformation execute-change-set")
    printf 'mocked change set execution\n'
    ;;
  "cloudformation wait")
    printf 'mocked stack waiter success\n'
    ;;
  "cloudformation describe-stacks")
    if [[ "$*" == *"--query"* ]]; then
      printf '%s\n' "CREATE_COMPLETE"
    else
      cat <<'JSON'
{"Stacks":[{"StackStatus":"REVIEW_IN_PROGRESS","Tags":[
  {"Key":"PortfolioId","Value":"001"},
  {"Key":"PortfolioSequence","Value":"001"},
  {"Key":"ReleaseId","Value":"aws-network-foundation-001"}
]}]}
JSON
    fi
    ;;
  *)
    echo "Unexpected AWS mock call: $*" >&2
    exit 90
    ;;
esac
MOCK_AWS
chmod +x "$TMP_DIR/bin/aws"
export PATH="$TMP_DIR/bin:$PATH"

STACK="aws-network-foundation-001-test"
REGION="us-east-1"
ACCOUNT="123456789012"
ARN="arn:aws:cloudformation:us-east-1:123456789012:changeSet/network-plan/abc123"

# Local validation is the safest entry point and must not require AWS credentials.
# Local validation must not call the AWS CLI.
bash "$ROOT_DIR/scripts/deploy.sh" --stack-name "$STACK" --region "$REGION" >/dev/null
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: local validation called AWS." >&2; exit 1; }

# Planning without an expected account must fail before making AWS calls.
if bash "$ROOT_DIR/scripts/deploy.sh" --stack-name "$STACK" --region "$REGION" --plan >/dev/null 2>&1; then
  echo "FAIL: plan proceeded without an expected account ID." >&2
  exit 1
fi
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: missing account ID triggered AWS calls." >&2; exit 1; }

# Account mismatch may call STS but must stop before Availability Zone or CloudFormation APIs.
export MOCK_AWS_ACCOUNT="999999999999"
if bash "$ROOT_DIR/scripts/deploy.sh" --stack-name "$STACK" --region "$REGION" --plan --expected-account-id "$ACCOUNT" >/dev/null 2>&1; then
  echo "FAIL: plan accepted a mismatched AWS account." >&2
  exit 1
fi
! grep -q "cloudformation\|ec2 describe-availability-zones" "$AWS_CALL_LOG" || {
  echo "FAIL: account mismatch reached a provisioning API." >&2; exit 1;
}
export MOCK_AWS_ACCOUNT="$ACCOUNT"

# Planning may use read and plan APIs but must never execute the proposed changes.
# Planning must create a non-executed change set and select two available standard AZs.
: > "$AWS_CALL_LOG"
bash "$ROOT_DIR/scripts/deploy.sh" --stack-name "$STACK" --region "$REGION" --plan --expected-account-id "$ACCOUNT" >/dev/null
grep -q "ec2 describe-availability-zones" "$AWS_CALL_LOG"
grep -q "cloudformation validate-template" "$AWS_CALL_LOG"
grep -q -- "--no-execute-changeset" "$AWS_CALL_LOG"
grep -q "cloudformation list-change-sets" "$AWS_CALL_LOG"
grep -q "cloudformation describe-change-set" "$AWS_CALL_LOG"
! grep -q "cloudformation execute-change-set" "$AWS_CALL_LOG" || {
  echo "FAIL: planning executed a change set." >&2; exit 1;
}

# The optional first web server is included only when the operator opts in during planning.
: > "$AWS_CALL_LOG"
MOCK_WITH_WEBSERVER="true" bash "$ROOT_DIR/scripts/deploy.sh" --stack-name "$STACK" --region "$REGION" \
  --plan --with-web-server --expected-account-id "$ACCOUNT" >/dev/null
grep -q "EnableWebServer=true" "$AWS_CALL_LOG"
grep -q "CAPABILITY_IAM" "$AWS_CALL_LOG"
! grep -q "cloudformation execute-change-set" "$AWS_CALL_LOG" || {
  echo "FAIL: optional web-server planning executed resources before review." >&2; exit 1;
}
unset MOCK_WITH_WEBSERVER

# Enabling the web-server switch without --plan must be rejected before AWS access.
: > "$AWS_CALL_LOG"
if bash "$ROOT_DIR/scripts/deploy.sh" --stack-name "$STACK" --region "$REGION" \
  --with-web-server >/dev/null 2>&1; then
  echo "FAIL: --with-web-server was accepted outside planning mode." >&2; exit 1
fi
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: invalid web-server invocation called AWS." >&2; exit 1; }

# Execution is blocked unless cost acknowledgement and exact ARN confirmation are supplied.
: > "$AWS_CALL_LOG"
if bash "$ROOT_DIR/scripts/deploy.sh" --stack-name "$STACK" --region "$REGION" \
  --execute --expected-account-id "$ACCOUNT" --change-set-arn "$ARN" \
  --confirm-change-set-arn "$ARN" >/dev/null 2>&1; then
  echo "FAIL: execution proceeded without cost acknowledgement." >&2
  exit 1
fi
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: missing charge acknowledgement called AWS." >&2; exit 1; }

if bash "$ROOT_DIR/scripts/deploy.sh" --stack-name "$STACK" --region "$REGION" \
  --execute --expected-account-id "$ACCOUNT" --change-set-arn "$ARN" \
  --confirm-change-set-arn "arn:wrong" --acknowledge-potential-charges >/dev/null 2>&1; then
  echo "FAIL: execution accepted a mismatched change-set confirmation." >&2
  exit 1
fi
[[ ! -s "$AWS_CALL_LOG" ]] || { echo "FAIL: mismatched change-set confirmation called AWS." >&2; exit 1; }

# An unapproved release ID tag must block execution even when account and ARN match.
: > "$AWS_CALL_LOG"
export MOCK_INVALID_CHANGE_SET_TAGS="true"
if printf '%s\n' "$ARN" | bash "$ROOT_DIR/scripts/deploy.sh" --stack-name "$STACK" --region "$REGION" \
  --execute --expected-account-id "$ACCOUNT" --change-set-arn "$ARN" \
  --confirm-change-set-arn "$ARN" --acknowledge-potential-charges >/dev/null 2>&1; then
  echo "FAIL: execution accepted a change set without its release ownership tag." >&2
  exit 1
fi
! grep -q "cloudformation execute-change-set" "$AWS_CALL_LOG" || {
  echo "FAIL: invalid change set was executed." >&2; exit 1;
}
unset MOCK_INVALID_CHANGE_SET_TAGS

# Only after every approval gate passes may the exact reviewed change set execute.
# A valid reviewed change set can execute only after the operator types its full ARN.
: > "$AWS_CALL_LOG"
printf '%s\n' "$ARN" | bash "$ROOT_DIR/scripts/deploy.sh" --stack-name "$STACK" --region "$REGION" \
  --execute --expected-account-id "$ACCOUNT" --change-set-arn "$ARN" \
  --confirm-change-set-arn "$ARN" --acknowledge-potential-charges >/dev/null
grep -q "cloudformation describe-change-set" "$AWS_CALL_LOG"
grep -q "cloudformation execute-change-set" "$AWS_CALL_LOG"
grep -q "cloudformation wait stack-create-complete" "$AWS_CALL_LOG"
grep -q "cloudformation describe-stacks" "$AWS_CALL_LOG"

echo "PASS: local-only preflight, account matching, AZ planning, explicit optional web-server planning, change-set scope, release-tag checks, cost acknowledgement, and interactive exact-ARN execution."
