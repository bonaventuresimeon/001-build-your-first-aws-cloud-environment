# Troubleshooting

## AWS credentials are unavailable

1. Confirm the profile exists with `aws configure list-profiles`.
2. For IAM Identity Center, run `aws sso login --profile YOUR_PROFILE`.
3. Confirm the profile's region and SSO settings locally.
4. Run `aws sts get-caller-identity --profile YOUR_PROFILE`.
5. Never add credentials to `terraform.tfvars`, source files, or Git.

## Terraform cannot find two Availability Zones

The configuration selects the first two available AZs in the selected region. Choose a region with at least two available AZs and rerun `terraform plan`.

## CIDR validation fails

The VPC CIDR must be valid IPv4 and large enough for the subnet calculations. Start with `10.20.0.0/16`. Ensure the selected range does not overlap with connected networks.

## Provider download or init fails

- Check internet access to the Terraform Registry.
- Confirm Terraform is version 1.17.3.
- Rerun `terraform init` after resolving the network issue.
- Do not delete or hand-edit `.terraform.lock.hcl` to hide a provider problem.

## A plan contains an unexpected resource

Stop. Do not apply. Save the plan output, inspect the configuration and variable inputs, and resolve the discrepancy first.

## Unexpected AWS charges

Check Billing and Cost Explorer. Inspect NAT Gateways, public IPv4 addresses, EC2, load balancers, endpoints, and data transfer. Destroy resources not required for the lab and verify deletion.
