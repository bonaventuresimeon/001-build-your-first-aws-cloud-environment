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
  'PublicSubnetAzA', 'PublicSubnetAzB', 'PrivateSubnetAzA', 'PrivateSubnetAzB',
  'PublicRouteTable', 'PublicDefaultRoute',
  'PrivateRouteTableAzA', 'PrivateRouteTableAzB',
  'PrivateS3Endpoint', 'WorkloadSecurityGroup'
];
const issues = [];
const missing = required.filter(name => !resources[name]);
if (template.AWSTemplateFormatVersion !== '2010-09-09') issues.push('unexpected CloudFormation template version');
if (missing.length) issues.push('missing resources: ' + missing.join(', '));

for (const subnetName of ['PublicSubnetAzA', 'PublicSubnetAzB', 'PrivateSubnetAzA', 'PrivateSubnetAzB']) {
  if (resources[subnetName]?.Properties?.MapPublicIpOnLaunch !== false) {
    issues.push(subnetName + ' must not auto-assign public IPv4 addresses');
  }
}
const azA = resources.PublicSubnetAzA?.Properties?.AvailabilityZone?.['Fn::Select']?.[0];
const azB = resources.PublicSubnetAzB?.Properties?.AvailabilityZone?.['Fn::Select']?.[0];
if (azA !== 0 || azB !== 1) issues.push('public subnets must select two distinct Availability Zone indexes');

const publicRoute = resources.PublicDefaultRoute?.Properties;
if (publicRoute?.GatewayId?.Ref !== 'InternetGateway' || publicRoute?.DestinationCidrBlock !== '0.0.0.0/0') {
  issues.push('public default route must target the Internet Gateway');
}
for (const routeTable of ['PrivateRouteTableAzA', 'PrivateRouteTableAzB']) {
  const hasInternetDefault = Object.values(resources).some(resource =>
    resource.Type === 'AWS::EC2::Route' &&
    resource.Properties?.RouteTableId?.Ref === routeTable &&
    resource.Properties?.DestinationCidrBlock === '0.0.0.0/0'
  );
  if (hasInternetDefault) issues.push(routeTable + ' must not have a general internet default route');
}
const endpoint = resources.PrivateS3Endpoint?.Properties;
if (endpoint?.VpcEndpointType !== 'Gateway') issues.push('private S3 endpoint must be a gateway endpoint');
if (!Array.isArray(endpoint?.RouteTableIds) ||
    endpoint.RouteTableIds.map(x=>x.Ref).sort().join(',') !== 'PrivateRouteTableAzA,PrivateRouteTableAzB') {
  issues.push('S3 gateway endpoint must be associated with both private route tables');
}
const sg = resources.WorkloadSecurityGroup?.Properties;
if (!Array.isArray(sg?.SecurityGroupIngress) || sg.SecurityGroupIngress.length !== 0) issues.push('workload security group must have no ingress rules');
if (!Array.isArray(sg?.SecurityGroupEgress) || sg.SecurityGroupEgress.length !== 0) issues.push('workload security group must have no egress rules by default');

const prohibited = ['AWS::EC2::NatGateway','AWS::EC2::Instance','AWS::RDS::DBInstance','AWS::ElasticLoadBalancingV2::LoadBalancer','AWS::EC2::EIP'];
if (Object.values(resources).some(resource=>prohibited.includes(resource.Type))) {
  issues.push('unexpected compute, NAT, database, load-balancer, or Elastic IP resource found');
}
for (const [name, resource] of Object.entries(resources)) {
  if (Array.isArray(resource.Properties?.Tags)) {
    const tags = Object.fromEntries(resource.Properties.Tags.map(tag=>[tag.Key,tag.Value]));
    if (tags.ReleaseId !== 'aws-network-foundation-001') issues.push(name + ' is missing the release ownership tag');
  }
}
if (/AKIA[0-9A-Z]{16}|-----BEGIN (RSA |EC )?PRIVATE KEY-----|gh[pousr]_[A-Za-z0-9_]{20,}/.test(JSON.stringify(template))) {
  issues.push('credential-like content found');
}

if (issues.length) {
  for (const issue of issues) console.error('FAIL: ' + issue);
  process.exit(1);
}
console.log('PASS: ' + Object.keys(resources).length + ' resources; two-AZ network; isolated private routing; S3 gateway endpoint; default-deny workload security group; release ownership tags; no compute or NAT.');
console.log('NOTE: local structural validation only. AWS CloudFormation service-side validation and live deployment remain separate release gates.');
