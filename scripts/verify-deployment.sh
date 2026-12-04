#!/usr/bin/env bash
# PURPOSE: perform read-only acceptance checks against the deployed AWS network.
# WHY: a successful CloudFormation operation must be followed by verification
# that actual AWS subnets, routes, endpoint attachments and security rules match design.
# INPUTS: stack name, Region and expected AWS account ID.
# SIDE EFFECTS: read-only AWS API calls; no resource changes or deletion.
# OUTPUT: PASS only when provider responses satisfy the 17-resource architecture.
# Resource IDs and Availability Zone names may appear in output; redact evidence.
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

# Store service responses temporarily instead of printing full JSON. The EXIT trap
# removes these files when validation finishes or fails.
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" --output json > "$TMP_DIR/stack.json"
aws cloudformation list-stack-resources --stack-name "$STACK_NAME" --region "$REGION" --output json > "$TMP_DIR/resources.json"

# Convert CloudFormation's logical-resource inventory to physical AWS IDs.
# Later commands use these IDs to inspect the actual VPC resources.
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
for key, value in {
    "PortfolioId": "001",
    "PortfolioSequence": "001",
    "ReleaseId": "aws-network-foundation-001"
}.items():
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

# Query actual deployed AWS objects. These are read-only Describe APIs;
# they inspect the resources and do not create or modify them.
aws ec2 describe-vpcs --vpc-ids "$VPC_ID" --region "$REGION" --output json > "$TMP_DIR/vpc.json"
aws ec2 describe-subnets --subnet-ids "$PUB_A" "$PUB_B" "$PRIV_A" "$PRIV_B" --region "$REGION" --output json > "$TMP_DIR/subnets.json"
aws ec2 describe-route-tables --route-table-ids "$PUB_RT" "$PRIV_RT_A" "$PRIV_RT_B" --region "$REGION" --output json > "$TMP_DIR/routes.json"
aws ec2 describe-internet-gateways --internet-gateway-ids "$IGW_ID" --region "$REGION" --output json > "$TMP_DIR/igw.json"
aws ec2 describe-vpc-endpoints --vpc-endpoint-ids "$ENDPOINT_ID" --region "$REGION" --output json > "$TMP_DIR/endpoints.json"
aws ec2 describe-security-groups --group-ids "$SG_ID" --region "$REGION" --output json > "$TMP_DIR/security-groups.json"

# Compare observed AWS state with the approved network design, including
# CIDRs, AZ placement, routing, endpoint associations, and security-group rules.
python3 - "$TMP_DIR" <<'PY'
import json, os, sys
root = sys.argv[1]
def read(name):
    with open(os.path.join(root, name + ".json"), encoding="utf-8") as handle:
        return json.load(handle)
ids = read("ids")

vpcs = read("vpc").get("Vpcs", [])
if len(vpcs) != 1 or vpcs[0].get("CidrBlock") != "10.20.0.0/16" or vpcs[0].get("State") != "available":
    raise SystemExit("ERROR: deployed VPC is missing, unavailable, or has an unexpected CIDR.")
vpc_id = vpcs[0]["VpcId"]

subnets = read("subnets").get("Subnets", [])
expected = {
    "PublicSubnetAzA": ("10.20.1.0/24", True),
    "PublicSubnetAzB": ("10.20.2.0/24", True),
    "PrivateSubnetAzA": ("10.20.101.0/24", False),
    "PrivateSubnetAzB": ("10.20.102.0/24", False)
}
by_id = {item.get("SubnetId"): item for item in subnets}
if set(by_id) != {ids[name] for name in expected}:
    raise SystemExit("ERROR: deployed subnet IDs differ from the CloudFormation resource inventory.")
for name, (cidr, public_tier) in expected.items():
    item = by_id[ids[name]]
    if item.get("VpcId") != vpc_id or item.get("CidrBlock") != cidr or item.get("State") != "available":
        raise SystemExit("ERROR: subnet does not match expected VPC/CIDR/available state: " + name)
    if item.get("MapPublicIpOnLaunch") is not False:
        raise SystemExit("ERROR: subnet auto-assigns public IPv4 addresses: " + name)
    item["ExpectedPublicTier"] = public_tier
az_a = by_id[ids["PublicSubnetAzA"]].get("AvailabilityZone")
az_b = by_id[ids["PublicSubnetAzB"]].get("AvailabilityZone")
if not az_a or not az_b or az_a == az_b:
    raise SystemExit("ERROR: the public subnets do not occupy two distinct Availability Zones.")
if by_id[ids["PrivateSubnetAzA"]].get("AvailabilityZone") != az_a:
    raise SystemExit("ERROR: private subnet A does not share AZ A with public subnet A.")
if by_id[ids["PrivateSubnetAzB"]].get("AvailabilityZone") != az_b:
    raise SystemExit("ERROR: private subnet B does not share AZ B with public subnet B.")

tables = read("routes").get("RouteTables", [])
tables_by_id = {item.get("RouteTableId"): item for item in tables}
expected_table_ids = {ids["PublicRouteTable"], ids["PrivateRouteTableAzA"], ids["PrivateRouteTableAzB"]}
if set(tables_by_id) != expected_table_ids:
    raise SystemExit("ERROR: route-table inventory differs from the three approved route tables.")
def associated_subnets(table):
    return {association.get("SubnetId") for association in table.get("Associations", []) if association.get("SubnetId")}
def default_routes(table):
    return [
        route for route in table.get("Routes", [])
        if route.get("DestinationCidrBlock") == "0.0.0.0/0"
        or route.get("DestinationIpv6CidrBlock") == "::/0"
    ]
public_table = tables_by_id[ids["PublicRouteTable"]]
if associated_subnets(public_table) != {ids["PublicSubnetAzA"], ids["PublicSubnetAzB"]}:
    raise SystemExit("ERROR: public route-table associations do not match both public subnets.")
public_defaults = default_routes(public_table)
if len(public_defaults) != 1 or public_defaults[0].get("GatewayId") != ids["InternetGateway"]:
    raise SystemExit("ERROR: public route table must have exactly one IPv4 default route to the Internet Gateway.")
for route_table_name in ("PrivateRouteTableAzA", "PrivateRouteTableAzB"):
    table = tables_by_id[ids[route_table_name]]
    if default_routes(table):
        raise SystemExit("ERROR: private route table has a general internet default route: " + route_table_name)
if associated_subnets(tables_by_id[ids["PrivateRouteTableAzA"]]) != {ids["PrivateSubnetAzA"]}:
    raise SystemExit("ERROR: private route table A is not associated only with private subnet A.")
if associated_subnets(tables_by_id[ids["PrivateRouteTableAzB"]]) != {ids["PrivateSubnetAzB"]}:
    raise SystemExit("ERROR: private route table B is not associated only with private subnet B.")

gateways = read("igw").get("InternetGateways", [])
if len(gateways) != 1 or not any(
    attachment.get("VpcId") == vpc_id and attachment.get("State") == "available"
    for attachment in gateways[0].get("Attachments", [])
):
    raise SystemExit("ERROR: Internet Gateway is not attached to the deployed VPC.")

endpoints = read("endpoints").get("VpcEndpoints", [])
if len(endpoints) != 1:
    raise SystemExit("ERROR: expected exactly one S3 Gateway Endpoint.")
endpoint = endpoints[0]
if endpoint.get("VpcEndpointType") != "Gateway" or not endpoint.get("ServiceName", "").endswith(".s3"):
    raise SystemExit("ERROR: endpoint is not the regional S3 Gateway Endpoint.")
if endpoint.get("State") != "available" or endpoint.get("VpcId") != vpc_id:
    raise SystemExit("ERROR: S3 Gateway Endpoint is not available in the deployed VPC.")
if set(endpoint.get("RouteTableIds", [])) != {ids["PrivateRouteTableAzA"], ids["PrivateRouteTableAzB"]}:
    raise SystemExit("ERROR: S3 Gateway Endpoint is not associated with both private route tables.")

groups = read("security-groups").get("SecurityGroups", [])
if len(groups) != 1:
    raise SystemExit("ERROR: expected exactly one workload security group.")
group = groups[0]
if group.get("GroupId") != ids["WorkloadSecurityGroup"] or group.get("VpcId") != vpc_id:
    raise SystemExit("ERROR: workload security group identity or VPC association is incorrect.")
if group.get("IpPermissions") != [] or group.get("IpPermissionsEgress") != []:
    raise SystemExit("ERROR: workload security group does not have deny-all ingress and egress rules.")

print("PASS: AWS live network acceptance checks.")
print("  VPC: " + vpc_id)
print("  Availability Zones: " + az_a + ", " + az_b)
print("  Subnets: 4 (2 public-routing, 2 isolated private)")
print("  Internet Gateway: attached")
print("  Private route tables: no internet default routes")
print("  S3 Gateway Endpoint: available and attached to both private route tables")
print("  Workload security group: zero ingress and zero egress rules")
print("  Compute and paid network appliances: excluded from the stack")
PY

echo "PASS: deployed network foundation is operationally verified in $REGION."
