import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const path = fileURLToPath(new URL('../infra/network-baseline.json', import.meta.url));
let template;
try {
  template = JSON.parse(readFileSync(path, 'utf8'));
} catch (error) {
  console.error('FAIL: invalid CloudFormation JSON: ' + error.message);
  process.exit(1);
}

const resources = template.Resources ?? {};
const required = [
  'VPC', 'InternetGateway', 'AttachInternetGateway',
  'PublicSubnetA', 'PublicSubnetB', 'PrivateSubnetA', 'PrivateSubnetB',
  'PublicRouteTable', 'PublicDefaultRoute',
  'PrivateRouteTableA', 'PrivateRouteTableB',
  'PrivateS3GatewayEndpoint', 'WorkloadSecurityGroup'
];
const issues = [];
const missing = required.filter(name => !resources[name]);
if (template.AWSTemplateFormatVersion !== '2010-09-09') issues.push('unexpected CloudFormation template version');
if (missing.length) issues.push('missing resources: ' + missing.join(', '));

const ingress = resources.WorkloadSecurityGroup?.Properties?.SecurityGroupIngress;
const egress = resources.WorkloadSecurityGroup?.Properties?.SecurityGroupEgress;
if (!Array.isArray(ingress) || ingress.length !== 0) issues.push('workload security group must have no ingress rules');
if (!Array.isArray(egress) || egress.length !== 0) issues.push('workload security group must have no egress rules by default');

for (const subnetName of ['PublicSubnetA', 'PublicSubnetB', 'PrivateSubnetA', 'PrivateSubnetB']) {
  if (resources[subnetName]?.Properties?.MapPublicIpOnLaunch !== false) {
    issues.push(subnetName + ' must not auto-assign public IPv4 addresses');
  }
}
if (resources.PublicDefaultRoute?.Properties?.GatewayId?.Ref !== 'InternetGateway') {
  issues.push('public default route must target the Internet Gateway');
}
if (resources.PublicDefaultRoute?.Properties?.DestinationCidrBlock !== '0.0.0.0/0') {
  issues.push('public default route must cover IPv4 internet destinations');
}
for (const routeTable of ['PrivateRouteTableA', 'PrivateRouteTableB']) {
  const hasInternetDefault = Object.values(resources).some(resource =>
    resource.Type === 'AWS::EC2::Route' &&
    resource.Properties?.RouteTableId?.Ref === routeTable &&
    resource.Properties?.DestinationCidrBlock === '0.0.0.0/0'
  );
  if (hasInternetDefault) issues.push(routeTable + ' must not have a general internet default route');
}
const endpoint = resources.PrivateS3GatewayEndpoint?.Properties;
if (endpoint?.VpcEndpointType !== 'Gateway') issues.push('private S3 endpoint must be a gateway endpoint');
if (!Array.isArray(endpoint?.RouteTableIds) || endpoint.RouteTableIds.length !== 2) {
  issues.push('S3 gateway endpoint must be associated with both private route tables');
}
const azA = resources.PublicSubnetA?.Properties?.AvailabilityZone?.['Fn::Select']?.[0];
const azB = resources.PublicSubnetB?.Properties?.AvailabilityZone?.['Fn::Select']?.[0];
if (azA !== 0 || azB !== 1) issues.push('public subnets must select two distinct Availability Zone indexes');
if (Object.values(resources).some(resource =>
  ['AWS::EC2::NatGateway', 'AWS::EC2::Instance', 'AWS::RDS::DBInstance',
   'AWS::ElasticLoadBalancingV2::LoadBalancer'].includes(resource.Type)
)) {
  issues.push('unexpected compute, NAT, database, or load-balancer resource found in the network foundation');
}
if (/AKIA[0-9A-Z]{16}|-----BEGIN (RSA |EC )?PRIVATE KEY-----|gh[pousr]_[A-Za-z0-9_]{20,}/.test(JSON.stringify(template))) {
  issues.push('credential-like content found');
}

if (issues.length) {
  for (const issue of issues) console.error('FAIL: ' + issue);
  process.exit(1);
}
console.log('PASS: ' + Object.keys(resources).length + ' resources; two-AZ network; isolated private routing; S3 gateway endpoint; default-deny workload security group; no compute or NAT.');
console.log('NOTE: local structural validation only. AWS CloudFormation service-side validation and live deployment remain separate release gates.');
