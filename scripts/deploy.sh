#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  cat <<'USAGE'
Usage:
  bash scripts/deploy.sh --stack-name portfolio-001-network --region us-east-1 [--deploy-workload-instance] [--execute] [--acknowledge-potential-charges]

Without --execute, the script performs preflight checks and prints the deployment plan.
A real deployment requires BOTH --execute and --acknowledge-potential-charges.
USAGE
}

STACK_NAME=""
REGION="${AWS_REGION:-${AWS_DEFAULT_REGION:-}}"
DEPLOY_INSTANCE="false"
EXECUTE="false"
ACKNOWLEDGE="false"

while (($#)); do
  case "$1" in
    --stack-name) STACK_NAME="${2:?Missing value for --stack-name}"; shift 2 ;;
    --region) REGION="${2:?Missing value for --region}"; shift 2 ;;
    --deploy-workload-instance) DEPLOY_INSTANCE="true"; shift ;;
    --execute) EXECUTE="true"; shift ;;
    --acknowledge-potential-charges) ACKNOWLEDGE="true"; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "ERROR: Unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ -n "$STACK_NAME" ]] || { echo "ERROR: --stack-name is required." >&2; usage >&2; exit 2; }
[[ "$STACK_NAME" =~ ^portfolio-001-[a-z0-9-]{1,96}$ ]] || { echo "ERROR: stack name must start with portfolio-001- and contain only lowercase letters, digits, and hyphens." >&2; exit 2; }
[[ -n "$REGION" ]] || { echo "ERROR: pass --region or set AWS_REGION." >&2; exit 2; }
command -v aws >/dev/null 2>&1 || { echo "ERROR: AWS CLI v2 is required." >&2; exit 1; }
command -v python3 >/dev/null 2>&1 || { echo "ERROR: Python 3 is required for local JSON checks." >&2; exit 1; }

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEMPLATE="$ROOT_DIR/infra/network-baseline.json"
[[ -f "$TEMPLATE" ]] || { echo "ERROR: CloudFormation template not found: $TEMPLATE" >&2; exit 1; }

python3 - "$TEMPLATE" "$DEPLOY_INSTANCE" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as f:
    template = json.load(f)
if template.get("Parameters", {}).get("DeployWorkloadInstance", {}).get("Default") != "false":
    raise SystemExit("ERROR: safety check failed; optional EC2 workload must default to disabled.")
if sys.argv[2] == "true" and "WorkloadInstance" not in template.get("Resources", {}):
    raise SystemExit("ERROR: requested optional EC2 workload resource is missing.")
print("PASS: CloudFormation JSON parsed and EC2 opt-in safety default verified.")
PY

echo "Deployment plan"
echo "  Stack: $STACK_NAME"
echo "  Region: $REGION"
echo "  Optional EC2: $DEPLOY_INSTANCE"
echo "  Template: $TEMPLATE"

if [[ "$EXECUTE" != "true" ]]; then
  echo "DRY RUN ONLY: no AWS resources will be created."
  echo "For a real deployment, add --execute --acknowledge-potential-charges."
  exit 0
fi

[[ "$ACKNOWLEDGE" == "true" ]] || { echo "ERROR: explicit cost acknowledgement is required." >&2; exit 2; }

IDENTITY="$(aws sts get-caller-identity --query Arn --output text --region "$REGION")"
[[ -n "$IDENTITY" && "$IDENTITY" != "None" ]] || { echo "ERROR: AWS identity check failed; configure an AWS SSO or role-based session." >&2; exit 1; }
echo "Authenticated AWS identity: $IDENTITY"
echo "WARNING: deployed resources may incur charges. AWS Budgets are alerts, not hard spending caps."

aws cloudformation validate-template --template-body "file://$TEMPLATE" --region "$REGION"
aws cloudformation deploy \
  --template-file "$TEMPLATE" \
  --stack-name "$STACK_NAME" \
  --region "$REGION" \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides "DeployWorkloadInstance=$DEPLOY_INSTANCE" "InstanceType=t3.micro" \
  --tags PortfolioSequence=001 Track=CloudEngineering ManagedBy=portfolio-automation

echo "Deployment command completed. Verify stack status, outputs, and resources before proceeding."
