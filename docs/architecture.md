# Architecture and design decisions

## Scope

Project 001 creates a small, two-Availability-Zone VPC network foundation. It is intentionally a network-only lab. No compute, database, load balancer, NAT Gateway, Elastic IP, or VPC endpoint is deployed.

## Address plan

Default VPC CIDR: `10.20.0.0/16`.

| Tier | Availability Zone 1 | Availability Zone 2 | Route behaviour |
|---|---|---|---|
| Public | `10.20.0.0/24` | `10.20.1.0/24` | Default route to the Internet Gateway |
| Private | `10.20.100.0/24` | `10.20.101.0/24` | No default route to the Internet Gateway |

Terraform calculates subnet ranges with `cidrsubnet`; the table describes the default input, not hard-coded addresses.

## Components

- VPC with DNS resolution and DNS hostnames enabled.
- Two public and two private subnets in the first two available Availability Zones.
- One Internet Gateway attached to the VPC.
- One public route table with `0.0.0.0/0` routed to the Internet Gateway.
- One private route table with no Internet default route.
- Explicit subnet-to-route-table associations.
- One baseline security group with no ingress rules and outbound access enabled.

A subnet is public because its associated route table contains a route to an Internet Gateway. A subnet is private when it has no such route. A workload in a public subnet still needs a public address to communicate directly over the public IPv4 Internet. This project does not automatically assign public IPv4 addresses.

## Deliberate exclusions

- **NAT Gateway:** omitted because it has hourly and per-GB processing charges.
- **EC2 and other compute:** omitted to prevent unexpected runtime charges.
- **Elastic IP/public IPv4 allocation:** omitted.
- **Interface VPC endpoints:** omitted because they can have hourly and data-processing charges.
- **Ingress rules:** omitted; add only application-specific, narrowly scoped rules in a later project.

## Design trade-offs

A shared route table per tier reduces moving parts for a beginner lab. Production environments may use per-AZ route tables, centralised egress, network firewalls, VPC Flow Logs, endpoint policies, and stronger segmentation. Those additions are outside this low-cost baseline.
