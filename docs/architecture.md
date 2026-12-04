# Architecture: 001 — Build Your First AWS Environment

## Design objective

Build the network layer of the first AWS environment: provide a multi-Availability-Zone VPC foundation with explicit public ingress boundaries, isolated application subnets, private S3 access, and a default-deny workload security group. The stack does not deploy application compute or managed application services.

## Address plan

| Tier | Availability Zone A | Availability Zone B | Route policy |
|---|---|---|---|
| Public ingress | 10.20.1.0/24 | 10.20.2.0/24 | Default route to Internet Gateway |
| Isolated application | 10.20.101.0/24 | 10.20.102.0/24 | No general internet default route |

VPC CIDR: 10.20.0.0/16.

The template selects the first two Availability Zones returned as available to the deploying account in the selected Region. The deployment preflight rejects a Region where fewer than two zones are available.

## Traffic boundaries

- The Internet Gateway is attached to the VPC.
- Public ingress subnets share a public route table with a default route to the Internet Gateway.
- Public subnets do not auto-assign public IPv4 addresses.
- Each isolated application subnet has its own route table.
- Private route tables have no default route to the Internet Gateway or a NAT Gateway.
- An S3 gateway endpoint is associated with both private route tables.
- The baseline workload security group has empty ingress and egress rule arrays.

## Deliberate exclusions

No EC2, ECS, EKS, RDS, NAT Gateway, Elastic IP, load balancer, or paid interface endpoint is created. This keeps the network foundation independent of compute lifecycle and avoids recurring charges from optional services.

## Workload onboarding

Before deploying an application:
1. Define required source, destination, protocol, and port flows.
2. Add narrow ingress rules from approved security-group identities or CIDRs.
3. Add narrow egress rules for required dependencies.
4. Decide whether private egress is required. If so, select and cost-review an egress architecture (for example, NAT, egress proxy, or service endpoints) separately.
5. Add workload identity, secrets management, logging, monitoring, encryption, backup, and recovery controls.
6. Test availability-zone failure behavior at the application layer.
7. Review security and cost changes before deployment.

The network foundation alone does not make an attached workload production-ready.
