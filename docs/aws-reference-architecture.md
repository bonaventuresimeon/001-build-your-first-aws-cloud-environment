# AWS architecture and operational references

This document records the primary AWS documentation used to validate the network design, service behavior, deployment process, security posture, and cleanup controls. These are upstream product references; regional service availability and pricing must be checked again at deployment time.

## Network architecture

1. [What is Amazon VPC?](https://docs.aws.amazon.com/vpc/latest/userguide/what-is-amazon-vpc.html) — VPC boundaries, subnets, routing, gateways, and pricing context.
2. [Amazon VPC pricing](https://aws.amazon.com/vpc/pricing/) — current charges for VPC-related features, including public IPv4 addresses and paid networking components.
3. [AWS CloudFormation: AWS::EC2::VPCEndpoint](https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ec2-vpcendpoint.html) — infrastructure-as-code definition for the S3 Gateway Endpoint.
4. [Gateway endpoints](https://docs.aws.amazon.com/vpc/latest/privatelink/gateway-endpoints.html) — gateway endpoints provide access to S3 and DynamoDB without NAT or an Internet Gateway and have no additional endpoint charge.
5. [Gateway endpoints for Amazon S3](https://docs.aws.amazon.com/vpc/latest/privatelink/vpc-endpoints-s3.html) — route-table association, supported connectivity, and pricing details for S3 gateway access.
6. [AWS CloudFormation: AWS::EC2::SecurityGroup](https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ec2-securitygroup.html) — ingress and egress behavior. The workload group explicitly declares empty ingress and egress arrays so the default allow-all outbound behavior is not relied upon.
7. [Fn::GetAZs](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/intrinsic-function-reference-getavailabilityzones.html) — retrieves Availability Zones available to the account in the selected Region.

## Deployment and identity

8. [Install AWS CLI v2 on Linux](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) — supported installation procedure.
9. [Configure the AWS CLI to use IAM Identity Center](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sso.html) — federated authentication using short-lived sessions.
10. [Validate CloudFormation templates](https://docs.aws.amazon.com/cli/latest/reference/cloudformation/validate-template.html) — provider-side template validation.
11. [Deploy CloudFormation stacks with the AWS CLI](https://docs.aws.amazon.com/cli/latest/reference/cloudformation/deploy/index.html) — stack deployment behavior and command options.
12. [CloudFormation best practices](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/best-practices.html) — IAM, permissions, change management, and infrastructure lifecycle guidance.

## Cleanup and residual resources

13. [Delete a CloudFormation stack](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/cfn-console-delete-stack.html) — normal deletion and retained-resource behavior.
14. [CloudFormation stack events and status codes](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/view-stack-events.html) — interpreting DELETE_COMPLETE, DELETE_FAILED, and DELETE_SKIPPED.
15. [CloudFormation DeletionPolicy](https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-attribute-deletionpolicy.html) — resources retained after stack deletion can continue to exist and incur charges.
16. [CloudFormation delete-stack API](https://docs.aws.amazon.com/AWSCloudFormation/latest/APIReference/API_DeleteStack.html) — retention behavior for resources that fail deletion.

## Design decisions tied to these references

- The two-AZ subnet layout is created using account-visible Availability Zones in the chosen Region. Deployment must fail or be withheld when fewer than two suitable zones are available.
- The S3 Gateway Endpoint is associated with both private route tables. No NAT Gateway or interface endpoint is provisioned.
- The workload security group starts with no ingress and no egress. A consuming application must define its own narrowly scoped rules.
- This foundation contains no compute, database, load balancer, Elastic IP, or paid interface endpoint resources.
- A CloudFormation DELETE_COMPLETE state is necessary but not sufficient for cleanup acceptance. The cleanup audit checks resource history and performs a regional inventory query for resources tagged PortfolioSequence=001.
- A billing review is still required after AWS billing data has updated. The cleanup script cannot certify that the user's entire AWS account has no other charges.

## Verification boundary

The references support the design choices and documented service behavior. They do not constitute evidence that this particular template has passed AWS CloudFormation validation, that the stack has been deployed, or that cleanup has been completed. Those claims require recorded execution results from the selected AWS account and Region.
