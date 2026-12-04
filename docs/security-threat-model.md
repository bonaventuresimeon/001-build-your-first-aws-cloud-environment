# Security threat model

## Scope

This assessment covers the AWS VPC network foundation defined in infra/network-baseline.json and the operational scripts that create, verify, cancel and remove its CloudFormation stack. It does not certify application workloads, IAM roles outside this stack, host operating systems, or account-wide security posture.

## Assets

- VPC routing and subnet isolation.
- Workload network access policy.
- Private access to Amazon S3 through the S3 Gateway Endpoint.
- CloudFormation change-set execution and stack deletion authority.
- AWS account identity and short-lived credentials.
- Release ownership tags and evidence records.

## Trust boundaries

| Boundary | Threat | Current control | Residual requirement |
|---|---|---|---|
| Public-routing tier | Unintended inbound access | No compute is deployed; no public IPv4 auto-assignment; workload security group has no ingress | Add only application-specific ingress after review and verify public addressing separately |
| Private application tier | Direct internet exposure | No public IPv4 assignment; no general internet default route | Review every additional route and service endpoint |
| Workload egress | Data exfiltration or command-and-control | Default-deny egress on the baseline security group | Add narrowly scoped egress only when onboarding an application |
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
- No application workload is included, so application security, runtime hardening and service resilience remain outside this release.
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
