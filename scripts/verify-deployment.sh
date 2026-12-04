#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  cat <<'USAGE'
Usage:
  bash scripts/verify-deployment.sh \
    --stack-name aws-network-foundation-001-prod \
    --region us-east-1 \
    --expected-account-id 123456789012

Read-only acceptance checks for the deployed two-AZ network foundation.
No resources are created, changed, or deleted.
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

[[ "$STACK_NAME" =~ ^aws-network-foundation-001-[a-z0-9-]{1,80}$ ]] || { echo "ERROR: invalid release stack name." >&2; exit 2; }
[[ -n "$REGION" ]] || { echo "ERROR: --region is required." >&2; exit 2; }
[[ "$EXPECTED_ACCOUNT_ID" =~ ^[0-9]{12}$ ]] || { echo "ERROR: expected AWS account ID must contain 12 digits." >&2; exit 2; }
command -v aws >/dev/null 2>&1 || { echo "ERROR: AWS CLI v2 is required." >&2; exit 1; }
command -v python3 >/dev/null 2>&1 || { echo "ERROR: Python 3 is required." >&2; exit 1; }

ACTUAL_ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text --region "$REGION")"
[[ "$ACTUAL_ACCOUNT_ID" == "$EXPECTED_ACCOUNT_ID" ]] || { echo "ERROR: authenticated AWS account does not match the expected account." >&2; exit 3; }

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" --output json > "$TMP_DIR/stack.json"
aws cloudformation list-stack-resources --stack-name "$STACK_NAME" --region "$REGION" --output json > "$TMP_DIR/resources.json"

python3 - "$TMP_DIR/stack.json" "$TMP_DIR/resources.json" > "$TMP_DIR/ids.json" <<'PY'
import json, sys
stack_data = json.load(open(sys.argv[1], encoding="utf-8"))
resource_data = json.load(open(sys.argv[2], encoding="utf-8"))
stacks = stack_data.get("Stacks", [])
if len(stacks) != 1:
    raise SystemExit("ERROR: exactly one CloudFormation stack must be returned.")
stack = stacks[0]
if stack.get("StackStatus") != "CREATE_COMPLETE":
    raise SystemExit("ERROR: stack status is not CREATE_COMPLETE: " + str(stack.get("StackStatus")))
tags = {item.get("Key"): item.get("Value") for item in stack.get("Tags", [])}
expected_tags = {
    "PortfolioId": "001",
    "PortfolioSequence": "001",
    "ReleaseId": "aws-network-foundation-001"
}
for key, value in expected_tags.items():
    if tags.get(key) != value:
        raise SystemExit("ERROR: missing or incorrect stack ownership tag: " + key)
expected_types = {
    "VPC": "AWS::EC2::VPC",
    "PublicSubnetAzA": "AWS::EC2::Subnet",
    "PublicSubnetAzB": "AWS::EC2::Subnet",
    "PrivateSubnetAzA": "AWS::EC2::Subnet",
    "PrivateSubnetAzB": "AWS::EC2::Subnet",
    "InternetGateway": "AWS::EC2::InternetGateway",
    "AttachInternetGateway": "AWS::EC2::VPCGatewayAttachment",
    "PublicRouteTable": "AWS::EC2::RouteTable",
    "PublicDefaultRoute": "AWS::EC2::Route",
    "PublicSubnetAzAAssociation": "AWS::EC2::SubnetRouteTableAssociation",
    "PublicSubnetAzBAssociation": "AWS::EC2::SubnetRouteTableAssociation",
    "PrivateRouteTableAzA": "AWS::EC2::RouteTable",
    "PrivateRouteTableAzB": "AWS::EC2::RouteTable",
    "PrivateSubnetAzAAssociation": "AWS::EC2::SubnetRouteTableAssociation",
    "PrivateSubnetAzBAssociation": "AWS::EC2::SubnetRouteTableAssociation",
    "PrivateS3Endpoint": "AWS::EC2::VPCEndpoint",
    "WorkloadSecurityGroup": "AWS::EC2::SecurityGroup"
}
items = resource_data.get("StackResourceSummaries", [])
mapping = {item.get("LogicalResourceId"): item for item in items}
if set(mapping) != set(expected_types):
    raise SystemExit("ERROR: deployed stack resource inventory differs from the approved 17-resource architecture.")
ids = {}
for logical_id, resource_type in expected_types.items():
    item = mapping[logical_id]
    if item.get("ResourceType") != resource_type or item.get("ResourceStatus") != "CREATE_COMPLETE":
        raise SystemExit("ERROR: incomplete or unexpected resource: " + logical_id)
    ids[logical_id] = item.get("PhysicalResourceId")
    if not ids[logical_id]:
        raise SystemExit("ERROR: missing physical resource ID: " + logical_id)
print(json.dumps(ids))
PY

VPC_ID="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["VPC"])' "$TMP_DIR/ids.json")"
PUB_A="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["PublicSubnetAzA"])' "$TMP_DIR/ids.json")"
PUB_B="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["PublicSubnetAzB"])' "$TMP_DIR/ids.json")"
PRIV_A="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["PrivateSubnetAzA"])' "$TMP_DIR/ids.json")"
PRIV_B="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["PrivateSubnetAzB"])' "$TMP_DIR/ids.json")"
PUB_RT="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["PublicRouteTable"])' "$TMP_DIR/ids.json")"
PRIV_RT_A="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["PrivateRouteTableAzA"])' "$TMP_DIR/ids.json")"
PRIV_RT_B="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["PrivateRouteTableAzB"])' "$TMP_DIR/ids.json")"
IGW_ID="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["InternetGateway"])' "$TMP_DIR/ids.json")"
ENDPOINT_ID="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["PrivateS3Endpoint"])' "$TMP_DIR/ids.json")"
SG_ID="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["WorkloadSecurityGroup"])' "$TMP_DIR/ids.json")"

aws ec2 describe-vpcs --vpc-ids "$VPC_ID" --region "$REGION" --output json > "$TMP_DIR/vpc.json"
aws ec2 describe-subnets --subnet-ids "$PUB_A" "$PUB_B" "$PRIV_A" "$PRIV_B" --region "$REGION" --output json > "$TMP_DIR/subnets.json"
aws ec2 describe-route-tables --route-table-ids "$PUB_RT" "$PRIV_RT_A" "$PRIV_RT_B" --region "$REGION" --output json > "$TMP_DIR/routes.json"
aws ec2 describe-internet-gateways --internet-gateway-ids "$IGW_ID" --region "$REGION" --output json > "$TMP_DIR/igw.json"
aws ec2 describe-vpc-endpoints --vpc-endpoint-ids "$ENDPOINT_ID" --region "$REGION" --output json > "$TMP_DIR/endpoints.json"
aws ec2 describe-security-groups --group-ids "$SG_ID" --region "$REGION" --output json > "$TMP_DIR/security-groups.json"

python3 - "$TMP_DIR" <<'PY'
import json, os, sys
root = sys.argv[1]
def read(name):
    with open(os.path.join(root, name + ".json"), encoding="utf-8") as handle:
        return json.load(handle)

vpc = read("vpc")["Vpcs"]
if len(vpc) != 1 or vpc[0].get("CidrBlock") != "10.20.0.0/16":
    raise SystemExit("ERROR: deployed VPC is missing or has an unexpected CIDR.")

subnets = read("subnets")["Subnets"]
expected = {
    "10.20.1.0/24": "public-a",
    "10.20.2.0/24": "public-b",
    "10.20.101.0/24": "private-a",
    "10.20.102.0/24": "private-b"
}
by_cidr = {item.get("CidrBlock"): item for item in subnets}
if set(by_cidr) != set(expected):
    raise SystemExit("ERROR: deployed subnet CIDRs differ from the approved address plan.")
for cidr, label in expected.items():
    item = by_cidr[cidr]
    if item.get("VpcId") != vpc[0]["VpcId"]:
        raise SystemExit("ERROR: subnet is attached to an unexpected VPC: " + label)
    if item.get("MapPublicIpOnLaunch") is not False:
        raise SystemExit("ERROR: subnet auto-assigns public IPv4: " + label)
zones = {item.get("AvailabilityZone") for item in subnets}
if len(zones) != 2:
    raise SystemExit("ERROR: four subnets do not span exactly two Availability Zones.")
if by_cidr["10.20.1.0/24"]["AvailabilityZone"] != by_cidr["10.20.101.0/24"]["AvailabilityZone"]:
    raise SystemExit("ERROR: public/private subnet AZ-A placement does not match.")
if by_cidr["10.20.2.0/24"]["AvailabilityZone"] != by_cidr["10.20.102.0/24"]["AvailabilityZone"]:
    raise SystemExit("ERROR: public/private subnet AZ-B placement does not match.")

route_tables = read("routes")["RouteTables"]
routes_by_id = {item["RouteTableId"]: item for item in route_tables}
if len(routes_by_id) != 3:
    raise SystemExit("ERROR: expected exactly three dedicated route tables.")
def associated_subnets(table):
    return {assoc.get("SubnetId") for assoc in table.get("Associations", []) if assoc.get("SubnetId")}
def default_internet_routes(table):
    return [route for route in table.get("Routes", []) if route.get("DestinationCidrBlock") == "0.0.0.0/0" or route.get("DestinationIpv6CidrBlock") == "::/0"]
expected_assoc = {
    "PublicRouteTable": {
        by_cidr["10.20.1.0/24"]["SubnetId"],
        by_cidr["10.20.2.0/24"]["SubnetId"]
    },
    "PrivateRouteTableAzA": {by_cidr["10.20.101.0/24"]["SubnetId"]},
    "PrivateRouteTableAzB": {by_cidr["10.20.102.0/24"]["SubnetId"]}
}
for name, ids in expected_assoc.items():
    table = next((x for x in route_tables if x["RouteTableId"] == ids_by_name[name]), None) if False else None
PY
