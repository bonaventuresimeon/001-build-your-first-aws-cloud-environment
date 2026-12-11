# Architecture: 001 — Build Your First AWS Environment

## Design objective

Build the network layer of the first AWS environment with a multi-Availability-Zone VPC, public-routing subnets, isolated private subnets, private S3 access, and a deny-all baseline workload security group. By default, no EC2 compute or managed application service is created. The operator can separately opt in to one small Amazon Linux 2023 EC2 demonstration server during the planning stage.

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

## Optional first workload

The default stack remains a network-only environment with 17 resources. When the operator plans with `--with-web-server`, CloudFormation adds four conditional resources:

- One Amazon Linux 2023 EC2 web server in public subnet A.
- One web security group with inbound TCP 80 only and outbound TCP 443 only. No inbound SSH rule is present.
- An EC2 role with the AWS-managed `AmazonSSMManagedInstanceCore` policy.
- An instance profile that attaches the role to the EC2 instance.

The instance requires IMDSv2, uses an encrypted 8 GiB gp3 root volume deleted at termination, propagates its release tags to that volume, and serves a basic HTTP learning page. The SSM Agent is enabled at boot and the instance is administered through Systems Manager Session Manager, not an SSH key.

This server is a learning workload, not a production website. It is public over HTTP and must not receive credentials or sensitive user data. Enabling it creates EC2, EBS, data-transfer, and one in-use public IPv4 cost exposure. AWS's current published public IPv4 rate is US$0.005 per hour. The four extra resources are all-or-none and are guarded by the `EnableWebServer` condition. The flag is accepted only for a reviewed plan; execution still requires independent approval of the exact change set.

## Deliberate exclusions

No ECS/EKS clusters, RDS database, NAT Gateway, Elastic IP allocation, load balancer, or paid interface endpoint is created. The optional web server is the only EC2 instance allowed in this project. The default deployment has no compute and no dedicated public IPv4 address.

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
