# Security threat model

## Scope

This assessment covers the AWS VPC network foundation defined in `infra/network-baseline.json`. It does not certify application workloads, IAM roles outside this stack, host operating systems, or account-wide security posture.

## Assets

- VPC routing and subnet isolation.
- Workload network access policy.
- Private access to Amazon S3 through a gateway endpoint.
- CloudFormation deployment and deletion authority.
- AWS account credentials and release evidence.

## Trust boundaries

| Boundary | Threat | Current control | Residual requirement |
|---|---|---|---|
| Public ingress to VPC | Unintended inbound access | No workload security-group ingress; no auto-assigned public IPv4 | Add only application-specific ingress after review |
| Private application tier | Direct internet exposure | No public IP assignment; no general internet route | Review every additional route and endpoint |
| Workload egress | Data exfiltration or command-and-control | Default-deny egress on baseline security group | Add narrowly scoped egress when onboarding workloads |
| AWS identity | Deployment into the wrong account | Expected 12-digit account ID checked before execution | Use least-privilege federated role and MFA |
| Infrastructure change | Accidental or malicious destructive update | Explicit execution and cost acknowledgement; account check | Review change set and require independent approval for production |
| Teardown | Deleting the wrong stack | Stack prefix, exact-name confirmation, interactive prompt | Verify account, Region, stack tags, and dependencies |
| Source repository | Secret leakage | No credentials embedded in template or scripts; local credential chain | Secret scanning and protected branch review remain release gates |

## Security assumptions and limitations

- The deployment identity is trusted to act within its IAM permissions.
- The account and Region are independently confirmed before execution.
- AWS service-side validation is still required.
- A default-deny security group is not a complete network firewall strategy; network ACLs, routing, endpoint policies, DNS, and workload controls also matter. This template does not create custom network ACLs, so AWS default network ACL behavior remains in place and must be reviewed for each workload.
- The S3 gateway endpoint uses AWS's default endpoint policy unless separately restricted. Production workloads should receive a narrowly scoped endpoint policy and bucket policies appropriate to their data boundaries.
- The template does not enable VPC Flow Logs. Logging retention and ingestion costs must be assessed before adding them.
- No application workload is included, so application-level security and resilience remain out of scope.

## Release security gates

- [ ] Review CloudFormation change set.
- [ ] Verify least-privilege deployment permissions.
- [ ] Confirm two-AZ placement and route isolation after deployment.
- [ ] Confirm empty ingress and egress rules on the baseline security group.
- [ ] Scan repository for credentials and sensitive identifiers.
- [ ] Record redacted service-side evidence.
- [ ] Verify teardown and inspect residual resources.
