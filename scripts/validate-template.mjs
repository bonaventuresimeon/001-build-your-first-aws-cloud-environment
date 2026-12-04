import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import assert from 'node:assert/strict';

const templatePath = fileURLToPath(new URL('../infra/network-baseline.json', import.meta.url));
let template;
try {
  template = JSON.parse(readFileSync(templatePath, 'utf8'));
} catch (error) {
  console.error('FAIL: invalid CloudFormation JSON:', error.message);
  process.exit(1);
}

const resources = template.Resources ?? {};
const required = [
  'VPC',
  'PublicSubnetAzA', 'PublicSubnetAzB',
  'PrivateSubnetAzA', 'PrivateSubnetAzB',
  'InternetGateway', 'AttachInternetGateway',
  'PublicRouteTable', 'PublicDefaultRoute',
  'PublicSubnetAzAAssociation', 'PublicSubnetAzBAssociation',
  'PrivateRouteTableAzA', 'PrivateRouteTableAzB',
  'PrivateSubnetAzAAssociation', 'PrivateSubnetAzBAssociation',
  'PrivateS3Endpoint', 'WorkloadSecurityGroup'
];
const missing = required.filter(name => !resources[name]);
const issues = [];

if (template.AWSTemplateFormatVersion !== '2010-09-09') issues.push('unexpected CloudFormation template version');
if (missing.length) issues.push('missing resources: ' + missing.join(', '));

function ipv4ToInt(address) {
  const octets = address.split('.').map(Number);
  if (octets.length !== 4 || octets.some(x => !Number.isInteger(x) || x < 0 || x > 255)) {
    throw new Error('invalid IPv4 address: ' + address);
  }
  return octets.reduce((value, octet) => (value * 256) + octet, 0);
}
function cidrRange(cidr) {
  const [address, prefixText] = cidr.split('/');
  const prefix = Number(prefixText);
  if (!Number.isInteger(prefix) || prefix < 0 || prefix > 32) throw new Error('invalid CIDR prefix: ' + cidr);
  const addressInt = ipv4ToInt(address);
  const mask = prefix === 0 ? 0 : (0xffffffff << (32 - prefix)) >>> 0;
  const start = addressInt & mask;
  const size = 2 ** (32 - prefix);
  return [start, start + size - 1];
}

const vpcCidr = resources.VPC?.Properties?.CidrBlock;
const subnetSpecs = [
  ['PublicSubnetAzA', '10.20.1.0/24', 0, true],
  ['PublicSubnetAzB', '10.20.2.0/24', 1, true],
  ['PrivateSubnetAzA', '10.20.101.0/24', 0, false],
  ['PrivateSubnetAzB', '10.20.102.0/24', 1, false]
];
try {
  const [vpcStart, vpcEnd] = cidrRange(vpcCidr);
  const ranges = [];
  for (const [name, expectedCidr, azIndex, publicSubnet] of subnetSpecs) {
    const props = resources[name]?.Properties;
    if (!props) continue;
    if (props.CidrBlock !== expectedCidr) issues.push(name + ' CIDR does not match the architecture');
    if (props.VpcId?.Ref !== 'VPC') issues.push(name + ' must reference the VPC');
    if (props.AvailabilityZone?.['Fn::Select']?.[0] !== azIndex) issues.push(name + ' Availability Zone selection is incorrect');
    if (props.MapPublicIpOnLaunch !== publicSubnet) issues.push(name + ' public IP assignment setting is incorrect');
    const [start, end] = cidrRange(props.CidrBlock);
    if (start < vpcStart || end > vpcEnd) issues.push(name + ' CIDR is outside the VPC range');
    ranges.push({ name, start, end });
  }
  for (let i = 0; i < ranges.length; i++) {
    for (let j = i + 1; j < ranges.length; j++) {
      if (ranges[i].start <= ranges[j].end && ranges[j].start <= ranges[i].end) {
        issues.push('overlapping subnet CIDRs: ' + ranges[i].name + ' and ' + ranges[j].name);
      }
    }
  }
} catch (error) {
  issues.push('CIDR validation failed: ' + error.message);
}

const publicRoute = resources.PublicDefaultRoute?.Properties;
if (publicRoute?.DestinationCidrBlock !== '0.0.0.0/0' || publicRoute?.GatewayId?.Ref !== 'InternetGateway') {
  issues.push('public default route must target the Internet Gateway');
}
if (publicRoute?.RouteTableId?.Ref !== 'PublicRouteTable') issues.push('public default route must use PublicRouteTable');

const expectedAssociations = [
  ['PublicSubnetAzAAssociation', 'PublicSubnetAzA', 'PublicRouteTable'],
  ['PublicSubnetAzBAssociation', 'PublicSubnetAzB', 'PublicRouteTable'],
  ['PrivateSubnetAzAAssociation', 'PrivateSubnetAzA', 'PrivateRouteTableAzA'],
  ['PrivateSubnetAzBAssociation', 'PrivateSubnetAzB', 'PrivateRouteTableAzB']
];
for (const [name, subnet, routeTable] of expectedAssociations) {
  const props = resources[name]?.Properties;
  if (props?.SubnetId?.Ref !== subnet || props?.RouteTableId?.Ref !== routeTable) {
    issues.push(name + ' has an invalid subnet/route-table association');
  }
}

const endpoint = resources.PrivateS3Endpoint?.Properties;
if (endpoint?.VpcEndpointType !== 'Gateway') issues.push('private S3 access must use a gateway endpoint');
const serviceName = endpoint?.ServiceName?.['Fn::Sub'] ?? '';
if (!serviceName.startsWith('com.amazonaws.') || !serviceName.endsWith('.s3')) issues.push('S3 gateway endpoint service name is invalid');
const endpointRouteTables = new Set((endpoint?.RouteTableIds ?? []).map(x => x.Ref));
if (endpointRouteTables.size !== 2 || !endpointRouteTables.has('PrivateRouteTableAzA') || !endpointRouteTables.has('PrivateRouteTableAzB')) {
  issues.push('S3 gateway endpoint must associate with both private route tables');
}

const sg = resources.WorkloadSecurityGroup?.Properties;
if (!Array.isArray(sg?.SecurityGroupIngress) || sg.SecurityGroupIngress.length !== 0) issues.push('workload security group must have no ingress rules');
if (!Array.isArray(sg?.SecurityGroupEgress) || sg.SecurityGroupEgress.length !== 0) issues.push('workload security group must have no egress rules');

const prohibited = new Set([
  'AWS::EC2::Instance', 'AWS::EC2::NatGateway', 'AWS::RDS::DBInstance',
  'AWS::ElasticLoadBalancingV2::LoadBalancer', 'AWS::EC2::EIP'
]);
const prohibitedResources = Object.entries(resources).filter(([, item]) => prohibited.has(item.Type));
if (prohibitedResources.length) issues.push('out-of-scope resources: ' + prohibitedResources.map(([name]) => name).join(', '));
if (/AKIA[0-9A-Z]{16}|-----BEGIN (RSA |EC )?PRIVATE KEY-----|gh[pousr]_[A-Za-z0-9_]{20,}/.test(JSON.stringify(template))) {
  issues.push('credential-like content found');
}

if (issues.length) {
  for (const issue of issues) console.error('FAIL:', issue);
  process.exit(1);
}
console.log('PASS: two-AZ subnets, CIDR boundaries, route associations, S3 gateway endpoint, deny-all security group, and resource scope.');
console.log('NOTE: structural validation only; AWS CloudFormation service-side validation is a separate release gate.');
