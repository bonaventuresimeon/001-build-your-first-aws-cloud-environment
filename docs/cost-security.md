# Cost, security, and threat considerations

## Cost boundary

The configuration creates only a VPC, subnets, route tables, route associations, an Internet Gateway, and a security group. AWS states that VPC usage itself and an Internet Gateway have no separate charge. This does not mean every resource placed in a VPC is free.

Explicitly excluded resources include NAT Gateways, EC2 instances, Elastic IP addresses, load balancers, RDS, and paid VPC endpoints. NAT Gateways are billed by availability-hour and data processed. Public IPv4 addresses and data transfer can also incur charges under current AWS pricing.

Before any live apply:
1. Confirm the AWS account and region.
2. Review the complete Terraform plan.
3. Check current regional prices and account budgets.
4. Confirm that no unexpected resources are proposed.
5. Keep deployment limited to the resources listed in this project.

## Security baseline

- No inbound security-group rules are defined.
- No public IPv4 address is automatically assigned to subnet workloads.
- Private subnets have no default route to an Internet Gateway.
- No credentials or secrets are stored in Terraform variables or repository files.
- AWS authentication is delegated to the standard credential chain or a named CLI profile.
- Resource tags identify the project and environment.

The baseline security group allows outbound traffic to any IPv4 destination. This is a teaching baseline, not a complete production egress policy. Restrict outbound traffic to workload requirements before production use.

## Threat considerations

| Threat | Initial control | Remaining work |
|---|---|---|
| Accidental public workload exposure | No automatic public IP; no ingress rules | Workload-specific security review |
| Private workload internet exposure | No private default route to IGW | Decide whether controlled egress is required |
| Credential leakage | No secrets in repository; AWS credential chain | Secret scanning and IAM review |
| Uncontrolled cloud spend | No NAT or compute; explicit apply gate | Account budgets/alerts and billing review |
| Configuration drift | Terraform-managed network resources | State protection and drift detection |

## References

- [Amazon VPC pricing](https://aws.amazon.com/vpc/pricing/)
- [Internet Gateway basics and pricing](https://docs.aws.amazon.com/vpc/latest/userguide/VPC_Internet_Gateway.html)
- [NAT Gateway pricing](https://docs.aws.amazon.com/vpc/latest/userguide/nat-gateway-pricing.html)
- [AWS VPC security](https://docs.aws.amazon.com/vpc/latest/userguide/infrastructure-security.html)
