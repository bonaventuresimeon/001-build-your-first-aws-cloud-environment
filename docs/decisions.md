# Architecture decision records

These records explain not only the selected design but why each choice was made and what trade-off it creates.

## ADR-001: AWS CloudFormation JSON

**Decision:** define the network using native AWS CloudFormation.

**Reason:** CloudFormation is the native AWS infrastructure-as-code service. A JSON template can be reviewed and version-controlled without introducing a separate Terraform provider installation for this AWS-specific foundation.

**Trade-off:** the template is AWS-specific. Terraform or OpenTofu can be compared in a later infrastructure release, but the same resources should not be managed by two state owners at once.

## ADR-002: No NAT Gateway or general private internet egress

**Decision:** private subnet route tables have no general internet default route. The only private service route in this release is the S3 Gateway Endpoint.

**Reason:** a NAT Gateway has hourly and data-processing charges. This foundation needs private S3 routing without adding that recurring service cost.

**Trade-off:** applications placed in the private subnets cannot reach arbitrary public services unless a separately reviewed egress architecture is added. Options include a NAT design, controlled egress proxy, or suitable service endpoints, each with its own security and cost review.

## ADR-003: No compute or application services in the network foundation

**Decision:** do not create EC2, ECS, EKS, RDS, load balancers, Elastic IP addresses, or paid interface endpoints in this release.

**Reason:** this release owns the reusable network boundary only. Separating network foundation from application compute makes resource ownership, teardown, cost review, and dependency management clearer. It also avoids creating idle billable services merely to demonstrate a deployment.

**Trade-off:** a deployed network stack is not, by itself, a running application. The application service that consumes it must be delivered, secured, monitored, and operated separately.

## ADR-004: Deny-all workload security group

**Decision:** define empty ingress and egress rules on the baseline workload security group.

**Reason:** AWS security groups are stateful virtual firewalls. A deny-all starting point avoids allowing arbitrary outbound traffic by default and makes the consuming application declare its real network dependencies.

**Trade-off:** a workload attached to this group cannot communicate until reviewed rules are added. A service release must state its source, destination, protocol and port requirements and validate those flows.

## ADR-005: Two Availability Zones with explicit parameters

**Decision:** use two explicit Availability Zone parameters and four subnets: one public-routing and one isolated private subnet in each zone. CloudFormation Rules reject selecting the same zone twice.

**Reason:** two-zone placement provides a reusable network layout for workloads that need to distribute components across zones. Explicit account-visible zone names avoid relying on assumed names that might not be available in the selected account and Region.

**Trade-off:** the account and Region must expose at least two suitable standard Availability Zones. Availability Zone names are account-scoped; compare the actual selected names in the deployment plan.

## ADR-006: S3 Gateway VPC Endpoint

**Decision:** associate one S3 Gateway Endpoint with both private route tables.

**Reason:** the private subnets can reach Amazon S3 without a NAT Gateway or Internet Gateway route. AWS documents that Gateway Endpoints have no additional endpoint charge.

**Trade-off:** this endpoint provides access to S3 only. It does not provide general private internet access and should be constrained with endpoint policies and bucket policies when applications are onboarded.

## ADR-007: Review-only change set before execution

**Decision:** separate change-set planning from change-set execution.

**Reason:** the operator can inspect the actual AWS resource actions before resources are created. This is especially important when infrastructure may incur charges or expose a network.

**Trade-off:** the initial plan creates a CloudFormation REVIEW_IN_PROGRESS placeholder. An abandoned plan must be cancelled through the guarded cancellation script so the placeholder stack is removed safely.

## ADR-008: Verify actual AWS state after execution

**Decision:** include a read-only verifier that queries the deployed VPC, subnets, routes, endpoint, and security group.

**Reason:** source validation and a successful CloudFormation command do not prove that every deployed object has the expected live configuration.

**Trade-off:** verification needs an authenticated AWS session with read permissions. The script reports actual resource IDs and zone names, which must be redacted before public evidence is shared.
