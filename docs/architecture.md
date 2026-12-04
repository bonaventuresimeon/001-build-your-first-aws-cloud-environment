# Architecture

## Goal
Create an AWS network foundation with a public subnet, an isolated private subnet, and private S3 access through a gateway endpoint. The optional EC2 demonstration uses Systems Manager (SSM) rather than inbound SSH.

## Logical layout
- One VPC (10.20.0.0/16) with DNS support and hostnames enabled.
- One public subnet (10.20.1.0/24) routed through an Internet Gateway.
- One private subnet (10.20.2.0/24) with no default internet route.
- One S3 gateway VPC endpoint associated with the private route table.
- One security group with no inbound rules.
- Optional Amazon Linux 2023 EC2 instance, disabled by default, with an SSM role and IMDSv2 required.

## Deliberate scope choices
This is a single-AZ learning baseline, not a production high-availability architecture. A NAT Gateway is intentionally omitted to avoid recurring charges. The private subnet is isolated except for the S3 gateway endpoint. Optional EC2 must be explicitly enabled.

## Network flow
The public subnet has a default route through the Internet Gateway. The private route table has no 0.0.0.0/0 route. Its S3 gateway endpoint adds service-prefix routes for S3. No inbound security-group rule is created; SSM management uses the instance's outbound connection and IAM instance profile.

## Security boundaries
- No SSH ingress or embedded credentials.
- EC2 is opt-in and requires explicit deployment and cost acknowledgement flags.
- EC2 role receives AmazonSSMManagedInstanceCore.
- IMDSv2 is mandatory.
- The endpoint does not bypass S3 IAM or bucket policies.
- Demo egress is intentionally broad for a first lab and must be restricted for production.

## Cost notes
VPC, subnet, route-table, Internet Gateway, and S3 gateway endpoint resources generally have no hourly charge, but confirm current regional pricing. Optional EC2, EBS storage, public IPv4, and data transfer may incur charges. Budget notifications are alerts, not hard spending limits.
