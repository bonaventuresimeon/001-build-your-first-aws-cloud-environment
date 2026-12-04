# Architecture decision records

## ADR-001: CloudFormation over Terraform
Decision: use native AWS CloudFormation JSON.
Reason: avoid adding Terraform installation and provider lifecycle complexity to a constrained workstation while teaching AWS-native infrastructure as code.
Trade-off: AWS-specific; Terraform can be introduced in a later project.

## ADR-002: No NAT Gateway in the baseline
Decision: keep the private subnet without general internet egress and add only an S3 gateway endpoint.
Reason: avoid recurring NAT Gateway costs in a beginner lab.
Trade-off: private workloads cannot reach arbitrary public services without a later, deliberately costed egress design.

## ADR-003: EC2 disabled by default
Decision: make the EC2 demonstration conditional and default it to false.
Reason: avoid accidental compute charges and require explicit operator acknowledgement.
Trade-off: the default network-only stack does not demonstrate a running VM.

## ADR-004: Systems Manager instead of SSH
Decision: use an instance role with AmazonSSMManagedInstanceCore and create no inbound security-group rules.
Reason: avoid opening port 22 and distributing SSH private keys.
Trade-off: SSM connectivity depends on correct IAM, agent, DNS, and outbound connectivity.
