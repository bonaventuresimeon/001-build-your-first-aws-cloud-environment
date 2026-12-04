#!/usr/bin/env bash
# PURPOSE: read-only verification of CloudFormation deletion history and any
# remaining AWS resources that carry this release's unique ReleaseId tag.
# WHY: a stack status alone can hide retained/skipped resources or leftovers
# created outside the stack. This audit adds a service inventory check.
# INPUTS: exact stack name, Region and expected 12-digit account ID.
# SIDE EFFECTS: AWS read APIs only; this script does not create, modify or delete.
# LIMIT: it cannot certify that the whole AWS account has no unrelated charges.
set -Eeuo pipefail

usage() {
  cat <<'USAGE'
Usage:
  bash scripts/audit-cleanup.sh --stack-name aws-network-foundation-001-prod --region us-east-1 --expected-account-id 123456789012

Read-only audit. Verifies CloudFormation deletion records and checks for surviving
AWS resources tagged ReleaseId=aws-network-foundation-001 in the selected Region.
USAGE
}

STACK_NAME=""
REGION="${AWS_REGION:-${AWS_DEFAULT_REGION:-}}"
EXPECTED_ACCOUNT_ID=""

while (($#)); do
  case "$1" in
    --stack-name) STACK_NAME="${2:?Missing value for --stack-name}"; shift 2 ;;
    --region) REGION="${2:?Missing value for --region}"; shift 2 ;;
    --expected-account-id) EXPECTED_ACCOUNT_ID="${2:?Missing value for --expected-account-id}"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "ERROR: Unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ "$STACK_NAME" =~ ^aws-network-foundation-001-[a-z0-9-]{1,80}$ ]] || { echo "ERROR: valid --stack-name is required." >&2; exit 2; }
[[ -n "$REGION" ]] || { echo "ERROR: pass --region or set AWS_REGION." >&2; exit 2; }
[[ "$EXPECTED_ACCOUNT_ID" =~ ^[0-9]{12}$ ]] || { echo "ERROR: a 12-digit --expected-account-id is required." >&2; exit 2; }
command -v aws >/dev/null 2>&1 || { echo "ERROR: AWS CLI v2 is required." >&2; exit 1; }
command -v python3 >/dev/null 2>&1 || { echo "ERROR: Python 3 is required." >&2; exit 1; }

ACTUAL_ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text --region "$REGION")"
[[ "$ACTUAL_ACCOUNT_ID" == "$EXPECTED_ACCOUNT_ID" ]] || {
  echo "ERROR: authenticated AWS account does not match the expected account." >&2
  exit 3
}
echo "Verified AWS account: $ACTUAL_ACCOUNT_ID ($REGION)"

# Inspect CloudFormation resource history. Every resource record must show
# DELETE_COMPLETE; retained/skipped or failed records stop the audit.
STACK_RESOURCES="$(aws cloudformation list-stack-resources --stack-name "$STACK_NAME" --region "$REGION" --output json)"
python3 -c '
import json, sys
data = json.load(sys.stdin)
items = data.get("StackResourceSummaries", [])
if not items:
    raise SystemExit("ERROR: CloudFormation returned no resource history; cleanup cannot be certified.")
for item in items:
    print("{}: {} {}".format(item.get("LogicalResourceId", "?"), item.get("ResourceType", "?"), item.get("ResourceStatus", "UNKNOWN")))
bad = [x for x in items if x.get("ResourceStatus") != "DELETE_COMPLETE"]
if bad:
    print("ERROR: resources remain, were retained, or have an unexpected deletion status:")
    for item in bad:
        print("  {}: {}".format(item.get("LogicalResourceId"), item.get("ResourceStatus")))
    raise SystemExit(1)
print("PASS: all {} CloudFormation resource records report DELETE_COMPLETE.".format(len(items)))
' <<<"$STACK_RESOURCES"

# Reusable read-only inventory helper: query one AWS service and fail if
# any returned resource still has this release's unique tag.
check_empty() {
  local label="$1"
  local query="$2"
  shift 2
  local result
  result="$("$@" --region "$REGION" --filters "Name=tag:ReleaseId,Values=aws-network-foundation-001" --query "$query" --output json)"
  python3 -c '
import json, sys
label = sys.argv[1]
items = json.load(sys.stdin)
if items:
    print("FAIL: {}: {} tagged resources remain: {}".format(label, len(items), json.dumps(items)))
    raise SystemExit(1)
print("PASS: no tagged {} remain.".format(label))
' "$label" <<<"$result"
}

check_empty "VPCs" "Vpcs[].VpcId" aws ec2 describe-vpcs
check_empty "subnets" "Subnets[].SubnetId" aws ec2 describe-subnets
check_empty "Internet Gateways" "InternetGateways[].InternetGatewayId" aws ec2 describe-internet-gateways
check_empty "route tables" "RouteTables[].RouteTableId" aws ec2 describe-route-tables
check_empty "security groups" "SecurityGroups[].GroupId" aws ec2 describe-security-groups
check_empty "VPC endpoints" "VpcEndpoints[].VpcEndpointId" aws ec2 describe-vpc-endpoints
check_empty "EC2 instances" "Reservations[].Instances[].InstanceId" aws ec2 describe-instances
check_empty "EBS volumes" "Volumes[].VolumeId" aws ec2 describe-volumes
check_empty "network interfaces" "NetworkInterfaces[].NetworkInterfaceId" aws ec2 describe-network-interfaces
check_empty "Elastic IP addresses" "Addresses[].AllocationId" aws ec2 describe-addresses

# Check the Resource Groups Tagging API as a cross-service inventory in addition
# to the explicit EC2/VPC queries above.
TAGGED_RELEASE_RESOURCES="$(aws resourcegroupstaggingapi get-resources --tag-filters Key=ReleaseId,Values=aws-network-foundation-001 --resources-per-page 100 --output json)"
python3 -c '
import json, sys
items = json.load(sys.stdin).get("ResourceTagMappingList", [])
if items:
    print("FAIL: release-tagged resources remain:")
    for item in items:
        print("  {}".format(item.get("ResourceARN", "unknown ARN")))
    raise SystemExit(1)
print("PASS: Resource Groups Tagging API reports no active resources with the release ID.")
' <<<"$TAGGED_RELEASE_RESOURCES"

echo "PASS: CloudFormation records and tagged regional resource inventory are clear."
echo "Review the AWS Billing console after its reporting delay; this audit does not certify an account-wide zero bill."
