# AWS architecture and operational references

This document records the primary AWS documentation used to validate the first-environment learning sequence as well as the network design, service behavior, deployment process, security posture, and cleanup controls. These are upstream product references; regional service availability, account eligibility, and pricing must be checked again before live work.

## First AWS environment and account readiness

1. [Getting Started with AWS](https://docs.aws.amazon.com/getting-started/) — official entry point for account creation, environment setup, AWS fundamentals, and service tutorials.
2. [Security best practices for AWS account administrators](https://docs.aws.amazon.com/signin/latest/userguide/best-practices-admin.html) — root-user MFA, safeguarding root access, separate administration, temporary credentials, and least privilege.
3. [AWS IAM best practices](https://aws.amazon.com/iam/resources/best-practices/) — identity, temporary credentials, MFA, and permission boundaries.
4. [Create a cost budget](https://docs.aws.amazon.com/cost-management/latest/userguide/create-cost-budget.html) — create cost and forecast alert thresholds with email notifications.
5. [Plan your VPC](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-getting-started.html) — account permissions, IP ranges, Availability Zones, internet connectivity, and VPC creation.
6. [Creating your first CloudFormation stack](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/gettingstarted.walkthrough.html) — beginner walkthrough for provisioning resources, monitoring stack events, and cleanup.
7. [Working with CloudFormation templates](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/template-guide.html) — template structure, resource definitions, validation, and examples.
8. [Managing AWS resources as a CloudFormation stack](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/stacks.html) — stack lifecycle and the fact that underlying resources can incur charges.

## Optional EC2 workload and remote administration

1. [AWS CloudFormation: AWS::EC2::Instance](https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ec2-instance.html) — EC2 launch properties, network interfaces, user data, metadata options, storage, and tags.
2. [AWS CloudFormation: AWS::IAM::Role](https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-iam-role.html) — role trust policies and attached permissions.
3. [AWS CloudFormation: AWS::IAM::InstanceProfile](https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-iam-instanceprofile.html) — associates an IAM role with an EC2 instance.
4. [Amazon Linux 2023 AMIs with SSM Agent preinstalled](https://docs.aws.amazon.com/systems-manager/latest/userguide/ami-preinstalled-agent.html) — AWS-published Amazon Linux 2023 images commonly include SSM Agent; the agent should be checked and kept updated.
5. [Systems Manager Session Manager prerequisites](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-prerequisites.html) — managed-node requirements, IAM permissions, and outbound HTTPS connectivity to Systems Manager endpoints.
6. [Connect to EC2 using Session Manager](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/connect-with-systems-manager-session-manager.html) — browser-based or CLI shell access without an inbound SSH connection.
7. [EC2 Instance Metadata Service options](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/configuring-instance-metadata-options.html) — configure IMDSv2 and require token-based access.
8. [Amazon VPC public IPv4 pricing](https://aws.amazon.com/vpc/pricing/) — in-use and idle public IPv4 addresses are billed hourly. The published rate at the time of this guide review is US$0.005 per address-hour.
9. [Amazon EC2 On-Demand pricing](https://aws.amazon.com/ec2/pricing/on-demand/) — instance cost depends on Region, instance type, operating system, and usage.
10. [Propagate EC2 tags to EBS volumes](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/Using_Tags.html) — instance tags can be propagated to volumes at launch so cleanup inventory can find the associated EBS volume.

## Network architecture


1. [What is Amazon VPC?](https://docs.aws.amazon.com/vpc/latest/userguide/what-is-amazon-vpc.html) — VPC boundaries, subnets, routing, gateways, and pricing context.
2. [Amazon VPC pricing](https://aws.amazon.com/vpc/pricing/) — current charges for VPC-related features, including public IPv4 addresses and paid networking components.
3. [AWS CloudFormation: AWS::EC2::VPCEndpoint](https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ec2-vpcendpoint.html) — infrastructure-as-code definition for the S3 Gateway Endpoint.
4. [Gateway endpoints](https://docs.aws.amazon.com/vpc/latest/privatelink/gateway-endpoints.html) — gateway endpoints provide access to S3 and DynamoDB without NAT or an Internet Gateway and have no additional endpoint charge.
5. [Gateway endpoints for Amazon S3](https://docs.aws.amazon.com/vpc/latest/privatelink/vpc-endpoints-s3.html) — route-table association, supported connectivity, and pricing details for S3 gateway access.
6. [AWS CloudFormation: AWS::EC2::SecurityGroup](https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ec2-securitygroup.html) — ingress and egress behavior. The workload group explicitly declares empty ingress and egress arrays so the default allow-all outbound behavior is not relied upon.
7. [CloudFormation-supplied parameter types](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/cloudformation-supplied-parameter-types.html) — `AWS::EC2::AvailabilityZone::Name` constrains zone selection to an Availability Zone available to the account and Region.
8. [CloudFormation Rules syntax](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/rules-section-structure.html) — cross-parameter assertions reject selecting the same Availability Zone twice.

## Deployment and identity

9. [Install AWS CLI v2 on Linux](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) — supported installation procedure.
10. [Configure the AWS CLI to use IAM Identity Center](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sso.html) — federated authentication using short-lived sessions.
11. [Validate CloudFormation templates](https://docs.aws.amazon.com/cli/latest/reference/cloudformation/validate-template.html) — provider-side template validation.
12. [Deploy CloudFormation stacks with the AWS CLI](https://docs.aws.amazon.com/cli/latest/reference/cloudformation/deploy/index.html) — stack deployment behavior and command options.
13. [CloudFormation best practices](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/best-practices.html) — IAM, permissions, change management, and infrastructure lifecycle guidance.

14. [CloudFormation change sets](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/using-cfn-updating-stacks-changesets.html) — create, inspect, and then separately execute change sets; generating a change set does not itself apply its resource changes.
15. [AWS CLI deploy command](https://docs.aws.amazon.com/cli/latest/reference/cloudformation/deploy.html) — `--no-execute-changeset` stops after the change set is created.
16. [AWS CloudFormation cfn-lint guide](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/cfn-lint.html) — schema-based linting before provider-side validation.

## Cleanup and residual resources

17. [Delete a CloudFormation stack](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/cfn-console-delete-stack.html) — normal deletion and retained-resource behavior.
18. [CloudFormation stack events and status codes](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/view-stack-events.html) — interpreting DELETE_COMPLETE, DELETE_FAILED, and DELETE_SKIPPED.
19. [CloudFormation DeletionPolicy](https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-attribute-deletionpolicy.html) — resources retained after stack deletion can continue to exist and incur charges.
20. [CloudFormation delete-stack API](https://docs.aws.amazon.com/AWSCloudFormation/latest/APIReference/API_DeleteStack.html) — retention behavior for resources that fail deletion.

## Design decisions tied to these references

- The two-AZ subnet layout uses explicit CloudFormation `AWS::EC2::AvailabilityZone::Name` parameters selected from the authenticated account's available standard Availability Zones. A CloudFormation rule rejects duplicate zone selections.
- The S3 Gateway Endpoint is associated with both private route tables. No NAT Gateway or interface endpoint is provisioned.
- The workload security group starts with no ingress and no egress. A consuming application must define its own narrowly scoped rules.
- This foundation contains no compute, database, load balancer, Elastic IP, or paid interface endpoint resources.
- A CloudFormation DELETE_COMPLETE state is necessary but not sufficient for cleanup acceptance. The cleanup audit checks stack resource history and performs regional inventory queries for resources tagged with the release-specific `ReleaseId=aws-network-foundation-001` tag.
- A billing review is still required after AWS billing data has updated. The cleanup script cannot certify that the user's entire AWS account has no other charges.

## Verification boundary

The references support the design choices and documented service behavior. They do not constitute evidence that this particular template has passed AWS CloudFormation validation, that the stack has been deployed, or that cleanup has been completed. Those claims require recorded execution results from the selected AWS account and Region.
