#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  cat <<'USAGE'
Usage:
  bash scripts/deploy.sh --stack-name portfolio-001-network --region us-east-1 [--expected-account-id 123456789012] [--execute] [--acknowledge-potential-charges]

Without --execute, this performs a local preflight only and makes no AWS API calls.
A real deployment requires --execute, cost acknowledgement, and the expected AWS account ID.
USAGE
}

STACK_NAME=""
REGION="${AWS_REGION:-${AWS_DEFAULT_REGION:-}}"
EXPECTED_ACCOUNT_ID=""
EXECUTE="false"
ACKNOWLEDGE="false"

while (($#)); do
  case "$1" in
    --stack-name) STACK_NAME="${2:?Missing value for --stack-name}"; shift 2 ;;
    --region) REGION="${2:?Missing value for --region}"; shift 2 ;;
    --expected-account-id) EXPECTED_ACCOUNT_ID="${2:?Missing value for --expected-account-id}"; shift 2 ;;
    --execute) EXECUTE="true"; shift ;;
    --acknowledge-potential-charges) ACKNOWLEDGE="true"; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "ERROR: Unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ -n "$STACK_NAME" ]] || { echo "ERROR: --stack-name is required." >&2; usage >&2; exit 2; }
[[ "$STACK_NAME" =~ ^portfolio-001-[a-z0-9-]{1,96}$ ]] || {
  echo "ERROR: invalid stack name." >&2
  exit 2
}
[[ -n "$REGION" ]] || { echo "ERROR: pass --region or set AWS_REGION." >&2; exit 2; }

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEMPLATE="$ROOT_DIR/infra/network-baseline.json"
[[ -f "$TEMPLATE" ]] || { echo "ERROR: CloudFormation template not found: $TEMPLATE" >&2; exit 1; }
command -v python3 >/dev/null 2>&1 || { echo "ERROR: Python 3 is required." >&2; exit 1; }

python3 - "$TEMPLATE" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as f:
    template = json.load(f)
resources = template.get("Resources", {})
required = {
    "VPC", "PublicSubnetAzA", "PublicSubnetAzB",
    "PrivateSubnetAzA", "PrivateSubnetAzB", "InternetGateway",
    "AttachInternetGateway", "PublicRouteTable", "PublicDefaultRoute",
    "PublicSubnetAzAAssociation", "PublicSubnetAzBAssociation",
    "PrivateRouteTableAzA", "PrivateRouteTableAzB",
    "PrivateSubnetAzAAssociation", "PrivateSubnetAzBAssociation",
    "PrivateS3Endpoint", "WorkloadSecurityGroup"
}
missing = sorted(required - resources.keys())
if missing:
    raise SystemExit("ERROR: missing resources: " + ", ".join(missing))
sg = resources["WorkloadSecurityGroup"]["Properties"]
if sg.get("SecurityGroupIngress") != [] or sg.get("SecurityGroupEgress") != []:
    raise SystemExit("ERROR: workload security group must deny ingress and egress by default.")
endpoint = resources["PrivateS3Endpoint"]["Properties"]
if set(x["Ref"] for x in endpoint["RouteTableIds"]) != {"PrivateRouteTableAzA", "PrivateRouteTableAzB"}:
    raise SystemExit("ERROR: S3 gateway endpoint must attach to both private route tables.")
prohibited = {"AWS::EC2::Instance", "AWS::EC2::NatGateway", "AWS::RDS::DBInstance", "AWS::ElasticLoadBalancingV2::LoadBalancer", "AWS::EC2::EIP"}
actual = [name for name, item in resources.items() if item.get("Type") in prohibited]
if actual:
    raise SystemExit("ERROR: out-of-scope resources found: " + ", ".join(actual))
print("PASS: two-AZ architecture, private S3 routing, deny-all security group, and cost-scope checks.")
PY

echo "Deployment preflight"
echo "  Stack: $STACK_NAME"
echo "  Region: $REGION"
echo "  Availability Zones: 2"
echo "  Compute instances: none"
echo "  NAT Gateways: none"
echo "  Databases/load balancers: none"
echo "  Paid interface endpoints: none"
echo "  Template: $TEMPLATE"

if [[ "$EXECUTE" != "true" ]]; then
  echo "PREFLIGHT ONLY: no AWS API calls and no resources created."
  echo "For live deployment, pass --expected-account-id, --execute, and --acknowledge-potential-charges."
  exit 0
fi

[[ "$ACKNOWLEDGE" == "true" ]] || { echo "ERROR: explicit cost acknowledgement is required." >&2; exit 2; }
[[ "$EXPECTED_ACCOUNT_ID" =~ ^[0-9]{12}$ ]] || { echo "ERROR: a 12-digit --expected-account-id is required." >&2; exit 2; }
command -v aws >/dev/null 2>&1 || { echo "ERROR: AWS CLI v2 is required." >&2; exit 1; }

ACTUAL_ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text --region "$REGION")"
[[ "$ACTUAL_ACCOUNT_ID" == "$EXPECTED_ACCOUNT_ID" ]] || {
  echo "ERROR: authenticated AWS account does not match the expected account. No deployment was made." >&2
  exit 3
}
echo "Verified AWS account: $ACTUAL_ACCOUNT_ID"
echo "Region: $REGION"
echo "No EC2, NAT, database, load balancer, Elastic IP, or paid interface endpoint resources are included."

aws cloudformation validate-template \
  --template-body "file://$TEMPLATE" \
  --region "$REGION"

aws cloudformation deploy \
  --template-file "$TEMPLATE" \
  --stack-name "$STACK_NAME" \
  --region "$REGION" \
  --no-fail-on-empty-changeset \
  --tags PortfolioSequence=001 ManagedBy=portfolio-automation Track=CloudEngineering

echo "CloudFormation deployment command completed. Verify stack status and resource state before accepting the release."
