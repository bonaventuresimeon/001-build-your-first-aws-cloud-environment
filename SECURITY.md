# Security policy

## Reporting a vulnerability

Do not publish AWS credentials, private keys, access tokens, personal data, account identifiers, or exploitable details in public issues or Discussions. Report suspected vulnerabilities privately through the repository owner's GitHub contact route.

## Security boundaries in this release

- Never commit AWS credentials, private keys, session tokens, or personal data.
- Use short-lived federated credentials and MFA.
- Use least-privilege AWS permissions for validation, deployment, verification, and teardown.
- Verify the expected AWS account ID and Region before any change-set execution.
- Review the complete CloudFormation change set before approving resource creation.
- The workload security group begins with no ingress and no egress rules.
- Public-routing subnets do not automatically assign public IPv4 addresses.
- Private subnets have no general internet default route.
- No compute, database, NAT Gateway, load balancer, Elastic IP, or paid interface endpoint is created by this network foundation.
- Destructive teardown requires account and release-tag checks plus exact interactive confirmation.
- Cleanup verification checks CloudFormation deletion history and release-tagged resources; billing must still be reviewed separately.

## Scope and limitations

This release provides a network foundation only. It does not certify application workloads, account-wide IAM, operating systems, application security, logging retention, backup/recovery, or an organization's overall production security posture.

A default-deny security group is not a complete firewall strategy. Review routing, network ACLs, DNS, S3 endpoint policy, bucket policies, workload identity, encryption, logging, and application controls before attaching a service.

## Release security gates

- [ ] Review the threat model and CloudFormation change set.
- [ ] Verify least-privilege deployment permissions.
- [ ] Confirm two-AZ placement and route isolation after deployment.
- [ ] Confirm the workload security group has no ingress or egress rules before workload onboarding.
- [ ] Scan the repository for credentials and sensitive identifiers.
- [ ] Record redacted service-side evidence.
- [ ] Verify teardown and inspect residual resources.
