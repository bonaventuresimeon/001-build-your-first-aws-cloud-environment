# Security threat model

## Scope

This assessment covers the AWS VPC network foundation, the optional default-disabled Amazon Linux 2023 demonstration server, and the operational scripts that create, verify, cancel and remove the CloudFormation stack. It does not certify production application workloads, IAM roles outside this stack, third-party software, or the account-wide security posture.

## Assets

- VPC routing and subnet isolation.
- Workload network access policy and the optional web-server security group.
- Optional EC2 operating system, instance role, instance profile, encrypted root volume, and public IPv4 address.
- Private access to Amazon S3 through the S3 Gateway Endpoint.
- CloudFormation change-set execution and stack deletion authority.
- AWS account identity and short-lived credentials.
- Release ownership tags and evidence records.

## Trust boundaries

| Boundary | Threat | Current control | Residual requirement |
|---|---|---|---|
| Public-routing tier | Unintended inbound access | No compute is deployed in the default plan; public IPv4 auto-assignment is disabled; baseline workload security group has no ingress | If the optional server is enabled, verify its dedicated security group allows HTTP TCP 80 only, has no SSH rule, and the page contains no sensitive data |
| Private application tier | Direct internet exposure | No public IPv4 assignment; no general internet default route | Review every additional route and service endpoint |
| Optional web-server egress | Data exfiltration or command-and-control | Dedicated security group allows outbound HTTPS TCP 443 only; SSM is managed using an EC2 role and Session Manager rather than SSH | Review the necessity of broad HTTPS destinations; consider VPC endpoints or a controlled egress design for production |
| AWS identity | Deployment into the wrong account | Expected 12-digit account ID checked before plan execution and change-set execution | Use least-privilege federated identity and MFA |
| Infrastructure change | Accidental or malicious resource creation or modification | Non-executed change set, exact resource allow-list, release-tag checks, exact ARN confirmation and charge acknowledgement | Independently review the actual change set and require separate release approval |
| Abandoned plan | Stale or incorrect CloudFormation placeholder | Cancellation script requires unexecuted CREATE change set, REVIEW_IN_PROGRESS stack, no resources, matching owner tags, exact ARN and interactive confirmation | Investigate plans not created by this release; never delete unknown stack placeholders |
| Teardown | Deleting an unrelated or active stack | Exact stack prefix, expected account, three ownership tags, explicit flag and interactive exact-name confirmation | Verify Region, account, stack dependencies and approval before deletion |
| Residual resources | Retained or orphaned resources continue to exist or incur charges | CloudFormation history check, regional service inventory and Resource Groups Tagging API query | Investigate any untagged or unsupported resource class; review billing after delay |
| Source repository | Secret leakage or malicious changes | No credentials embedded in template or scripts; ignore common local secret files; mock safety tests | Secret scanning, protected-branch review and least-privilege repository administration remain release gates |

## Security assumptions and limitations

- The deployment identity is trusted to act within its IAM permissions.
- The account and Region are independently confirmed before execution.
- AWS service-side validation is still required before live deployment.
- A default-deny security group is not a complete network firewall strategy. Network ACLs, routing, endpoint policies, DNS, identity and workload controls also matter.
- This template does not create custom network ACLs. AWS default network ACL behavior remains in place and must be reviewed for each consuming application.
- The S3 Gateway Endpoint uses AWS's default endpoint policy unless separately restricted. Consuming applications should use a narrowly scoped endpoint policy and S3 bucket policies suitable for their data boundaries.
- The template does not enable VPC Flow Logs. Logging retention and ingestion charges must be assessed before adding them.
- The optional web server is a basic HTTP learning demonstration, not a production workload. It has no TLS, application authentication, WAF, or production monitoring and must not receive credentials or sensitive data.
- The optional instance is disabled by default. If it is enabled, EC2, EBS, public IPv4, and data-transfer charges apply while the resource is used; verify release tags and cleanup behavior after teardown.
- The live verifier checks network state. It does not prove application health, data protection, workload identity, or incident readiness.
- The cleanup audit is regional and tag-based for the resource classes it queries. It cannot certify that the user's whole AWS account has no billing.

## Release security gates

- [ ] Review the CloudFormation change set and exact resource actions.
- [ ] Verify least-privilege deployment permissions.
- [ ] Confirm the expected account ID and Region.
- [ ] Confirm two-AZ placement and route isolation after deployment.
- [ ] Confirm empty ingress and egress rules on the baseline security group.
- [ ] Scan source and evidence for credentials and sensitive identifiers.
- [ ] Record redacted service-side evidence.
- [ ] Verify teardown and inspect residual resources.
