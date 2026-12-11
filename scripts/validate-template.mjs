/*
 * PURPOSE: inspect the CloudFormation JSON locally and reject unsafe or
 * structurally inconsistent network definitions before AWS is contacted.
 * WHY: provider validation should not be the first place address overlap,
 * wrong route associations, or unsafe security defaults are discovered.
 * INPUT: infra/network-baseline.json, read relative to this module.
 * OUTPUT: PASS/FAIL messages and a non-zero exit when an invariant is broken.
 * SIDE EFFECTS: local file read only; no credentials and no AWS API calls.
 * LIMIT: this is a portfolio-specific structural validator, not cfn-lint
 * and not AWS CloudFormation service-side validation.
 */
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const templatePath = fileURLToPath(new URL('../infra/network-baseline.json', import.meta.url));
let template;
try {
  template = JSON.parse(readFileSync(templatePath, 'utf8'));
} catch (error) {
  console.error('FAIL: invalid CloudFormation JSON:', error.message);
  process.exit(1);
}

const resources = template.Resources ?? {};
const issues = [];
const required = [
  'VPC', 'InternetGateway', 'AttachInternetGateway',
  'PublicSubnetAzA', 'PublicSubnetAzB', 'PrivateSubnetAzA', 'PrivateSubnetAzB',
  'PublicRouteTable', 'PublicDefaultRoute',
  'PublicSubnetAzAAssociation', 'PublicSubnetAzBAssociation',
  'PrivateRouteTableAzA', 'PrivateRouteTableAzB',
  'PrivateSubnetAzAAssociation', 'PrivateSubnetAzBAssociation',
  'PrivateS3Endpoint', 'WorkloadSecurityGroup'
];
for (const name of required) if (!resources[name]) issues.push('missing required resource: ' + name);
if (template.AWSTemplateFormatVersion !== '2010-09-09') issues.push('unexpected CloudFormation template version');

const parameters = template.Parameters ?? {};
for (const name of ['AvailabilityZoneA', 'AvailabilityZoneB']) {
  if (parameters[name]?.Type !== 'AWS::EC2::AvailabilityZone::Name') {
    issues.push(name + ' must use the AWS Availability Zone parameter type');
  }
}
const azRule = template.Rules?.DistinctAvailabilityZones?.Assertions?.[0]?.Assert;
if (JSON.stringify(azRule) !== JSON.stringify({
  'Fn::Not': [{
    'Fn::Equals': [
      {'Ref':'AvailabilityZoneA'},
      {'Ref':'AvailabilityZoneB'}
    ]
  }]
})) issues.push('CloudFormation must reject duplicate Availability Zone selections');

// Convert dotted IPv4 notation to an integer so subnet ranges can be compared.
// This detects overlaps and addresses outside the VPC CIDR; it creates no AWS resources.
function ipv4ToInt(address) {
  const octets = address.split('.').map(Number);
  if (octets.length !== 4 || octets.some(x => !Number.isInteger(x) || x < 0 || x > 255)) {
    throw new Error('invalid IPv4 address: ' + address);
  }
  return octets.reduce((value, octet) => (value * 256) + octet, 0);
}
// Turn an address/prefix pair into an inclusive start/end range.
// The result is used for validation only; it does not allocate addresses in AWS.
function cidrRange(cidr) {
  const [address, prefixText] = String(cidr).split('/');
  const prefix = Number(prefixText);
  if (!Number.isInteger(prefix) || prefix < 0 || prefix > 32) throw new Error('invalid CIDR prefix: ' + cidr);
  const addressInt = ipv4ToInt(address);
  const mask = prefix === 0 ? 0 : (0xffffffff << (32 - prefix)) >>> 0;
  const start = addressInt & mask;
  const size = 2 ** (32 - prefix);
  return [start, start + size - 1];
}

try {
  const [vpcStart, vpcEnd] = cidrRange(resources.VPC?.Properties?.CidrBlock);
  const specs = [
    ['PublicSubnetAzA','10.20.1.0/24','AvailabilityZoneA'],
    ['PublicSubnetAzB','10.20.2.0/24','AvailabilityZoneB'],
    ['PrivateSubnetAzA','10.20.101.0/24','AvailabilityZoneA'],
    ['PrivateSubnetAzB','10.20.102.0/24','AvailabilityZoneB']
  ];
  const ranges = [];
  for (const [name, cidr, azParameter] of specs) {
    const props = resources[name]?.Properties;
    if (!props) continue;
    if (props.CidrBlock !== cidr) issues.push(name + ' CIDR does not match the approved address plan');
    if (props.VpcId?.Ref !== 'VPC') issues.push(name + ' must reference the VPC');
    if (props.AvailabilityZone?.Ref !== azParameter) issues.push(name + ' must reference ' + azParameter);
    if (props.MapPublicIpOnLaunch !== false) issues.push(name + ' must not auto-assign public IPv4 addresses');
    const [start,end] = cidrRange(props.CidrBlock);
    if (start < vpcStart || end > vpcEnd) issues.push(name + ' CIDR falls outside the VPC range');
    ranges.push({name,start,end});
  }
  for (let i=0;i<ranges.length;i++) {
    for (let j=i+1;j<ranges.length;j++) {
      if (ranges[i].start <= ranges[j].end && ranges[j].start <= ranges[i].end) {
        issues.push('overlapping subnet CIDRs: ' + ranges[i].name + ' and ' + ranges[j].name);
      }
    }
  }
} catch (error) {
  issues.push('CIDR validation failed: ' + error.message);
}

const publicRoute = resources.PublicDefaultRoute?.Properties;
if (publicRoute?.DestinationCidrBlock !== '0.0.0.0/0' || publicRoute?.GatewayId?.Ref !== 'InternetGateway' ||
    publicRoute?.RouteTableId?.Ref !== 'PublicRouteTable') {
  issues.push('public default route must use the Internet Gateway and public route table');
}
// Each subnet must use its intended route table. A wrong association can
// accidentally give an application subnet a route to the public internet.
const associationSpecs = [
  ['PublicSubnetAzAAssociation','PublicSubnetAzA','PublicRouteTable'],
  ['PublicSubnetAzBAssociation','PublicSubnetAzB','PublicRouteTable'],
  ['PrivateSubnetAzAAssociation','PrivateSubnetAzA','PrivateRouteTableAzA'],
  ['PrivateSubnetAzBAssociation','PrivateSubnetAzB','PrivateRouteTableAzB']
];
for (const [name,subnet,routeTable] of associationSpecs) {
  const props = resources[name]?.Properties;
  if (props?.SubnetId?.Ref !== subnet || props?.RouteTableId?.Ref !== routeTable) {
    issues.push(name + ' has an invalid subnet/route-table association');
  }
}
const internetRoutes = Object.values(resources).filter(item => item.Type === 'AWS::EC2::Route');
if (internetRoutes.length !== 1 || internetRoutes[0].Properties?.RouteTableId?.Ref !== 'PublicRouteTable') {
  issues.push('only the public route table may contain a default internet route');
}

// S3 Gateway Endpoint routing must be present in both isolated subnet route tables.
const endpoint = resources.PrivateS3Endpoint?.Properties;
if (endpoint?.VpcEndpointType !== 'Gateway') issues.push('private S3 access must use a gateway endpoint');
const serviceName = endpoint?.ServiceName?.['Fn::Sub'] ?? '';
if (!serviceName.startsWith('com.amazonaws.') || !serviceName.endsWith('.s3')) issues.push('S3 gateway endpoint service name is invalid');
const endpointTables = new Set((endpoint?.RouteTableIds ?? []).map(x => x.Ref));
if (endpointTables.size !== 2 || !endpointTables.has('PrivateRouteTableAzA') || !endpointTables.has('PrivateRouteTableAzB')) {
  issues.push('S3 gateway endpoint must use both private route tables');
}

const securityGroup = resources.WorkloadSecurityGroup?.Properties;
if (!Array.isArray(securityGroup?.SecurityGroupIngress) || securityGroup.SecurityGroupIngress.length !== 0) {
  issues.push('baseline workload security group must have no ingress rules');
}
if (!Array.isArray(securityGroup?.SecurityGroupEgress) || securityGroup.SecurityGroupEgress.length !== 0) {
  issues.push('baseline workload security group must have no egress rules');
}

// The first environment can optionally include one deliberately small public web
// server. It is disabled by default, uses Systems Manager instead of inbound SSH,
// and has a narrowly defined HTTP/HTTPS security-group policy.
const webResourceNames = [
  'WebServerSecurityGroup', 'WebServerRole', 'WebServerInstanceProfile', 'WebServerInstance'
];
const enableWebServer = parameters.EnableWebServer;
if (enableWebServer?.Type !== 'String' || enableWebServer.Default !== 'false' ||
    !Array.isArray(enableWebServer.AllowedValues) ||
    !enableWebServer.AllowedValues.includes('true') ||
    !enableWebServer.AllowedValues.includes('false')) {
  issues.push('EnableWebServer must default to false and allow only true or false');
}
if (parameters.WebServerInstanceType?.Default !== 't3.micro' ||
    !parameters.WebServerInstanceType?.AllowedValues?.includes('t3.micro')) {
  issues.push('optional web server must default to the small t3.micro instance type');
}
if (parameters.AmazonLinux2023AmiId?.Type !== 'AWS::SSM::Parameter::Value<AWS::EC2::Image::Id>' ||
    !String(parameters.AmazonLinux2023AmiId?.Default ?? '').includes('/aws/service/ami-amazon-linux-latest/')) {
  issues.push('optional web server must use the regional Amazon Linux 2023 public AMI parameter');
}
const webCondition = template.Conditions?.CreateWebServer;
if (JSON.stringify(webCondition) !== JSON.stringify({'Fn::Equals':[{'Ref':'EnableWebServer'},'true']})) {
  issues.push('optional web server condition must require EnableWebServer=true');
}
for (const name of webResourceNames) {
  const item = resources[name];
  if (!item || item.Condition !== 'CreateWebServer') {
    issues.push(name + ' must exist and be guarded by the CreateWebServer condition');
  }
}
const webSecurity = resources.WebServerSecurityGroup?.Properties;
const webIngress = webSecurity?.SecurityGroupIngress ?? [];
if (webIngress.length !== 1 || webIngress[0].IpProtocol !== 'tcp' ||
    webIngress[0].FromPort !== 80 || webIngress[0].ToPort !== 80 ||
    webIngress[0].CidrIp !== '0.0.0.0/0' ||
    webIngress.some(rule => rule.FromPort === 22 || rule.ToPort === 22)) {
  issues.push('optional web server security group must allow public HTTP 80 only and must not allow inbound SSH');
}
const webEgress = webSecurity?.SecurityGroupEgress ?? [];
if (webEgress.length !== 1 || webEgress[0].IpProtocol !== 'tcp' ||
    webEgress[0].FromPort !== 443 || webEgress[0].ToPort !== 443 ||
    webEgress[0].CidrIp !== '0.0.0.0/0') {
  issues.push('optional web server security group must restrict egress to HTTPS 443');
}
const role = resources.WebServerRole?.Properties;
if (role?.AssumeRolePolicyDocument?.Statement?.[0]?.Principal?.Service !== 'ec2.amazonaws.com' ||
    !role?.ManagedPolicyArns?.some(value => String(value['Fn::Sub'] ?? value).includes('AmazonSSMManagedInstanceCore'))) {
  issues.push('optional web server role must be assumable by EC2 and attach AmazonSSMManagedInstanceCore');
}
if (resources.WebServerInstanceProfile?.Properties?.Roles?.[0]?.Ref !== 'WebServerRole') {
  issues.push('optional web server instance profile must contain WebServerRole');
}
const webInstance = resources.WebServerInstance?.Properties;
if (webInstance?.ImageId?.Ref !== 'AmazonLinux2023AmiId' ||
    webInstance?.InstanceType?.Ref !== 'WebServerInstanceType' ||
    webInstance?.IamInstanceProfile?.Ref !== 'WebServerInstanceProfile') {
  issues.push('optional EC2 instance must use the approved AMI parameter, instance type, and instance profile');
}
const networkInterface = webInstance?.NetworkInterfaces?.[0];
if (webInstance?.NetworkInterfaces?.length !== 1 ||
    networkInterface?.SubnetId?.Ref !== 'PublicSubnetAzA' ||
    networkInterface?.AssociatePublicIpAddress !== true ||
    networkInterface?.GroupSet?.[0]?.Ref !== 'WebServerSecurityGroup') {
  issues.push('optional web server must use one public interface in subnet A and its dedicated security group');
}
if (webInstance?.MetadataOptions?.HttpTokens !== 'required' ||
    webInstance?.MetadataOptions?.HttpEndpoint !== 'enabled' ||
    webInstance?.MetadataOptions?.HttpPutResponseHopLimit !== 1) {
  issues.push('optional web server must require IMDSv2 with a hop limit of one');
}
if (webInstance?.CreditSpecification?.CpuCredits !== 'standard') {
  issues.push('optional burstable instance must use standard CPU credit mode');
}
if (webInstance?.PropagateTagsToVolumeOnCreation !== true) {
  issues.push('optional web-server EBS volumes must inherit release tags for cleanup inventory');
}
const rootVolume = webInstance?.BlockDeviceMappings?.[0]?.Ebs;
if (rootVolume?.Encrypted !== true || rootVolume?.DeleteOnTermination !== true ||
    rootVolume?.VolumeType !== 'gp3' || rootVolume?.VolumeSize !== 8) {
  issues.push('optional web server root volume must be encrypted 8 GiB gp3 and deleted with the instance');
}
const userData = webInstance?.UserData?.['Fn::Base64']?.['Fn::Sub'] ?? '';
if (!String(userData).includes('dnf install -y httpd') ||
    !String(userData).includes('systemctl enable --now amazon-ssm-agent') ||
    !String(userData).includes('systemctl enable httpd') ||
    !String(userData).includes('systemctl start httpd')) {
  issues.push('optional web server bootstrap must enable SSM Agent and install/start the Apache HTTP server');
}
if (template.Outputs?.WebServerURL?.Condition !== 'CreateWebServer') {
  issues.push('web server URL output must be conditional');
}

// No other EC2 instances, NAT Gateways, databases, load balancers, or Elastic IPs
// are allowed. The single instance above is an explicitly optional first workload.
const prohibited = new Set([
  'AWS::EC2::NatGateway','AWS::RDS::DBInstance',
  'AWS::ElasticLoadBalancingV2::LoadBalancer','AWS::EC2::EIP'
]);
const foundProhibited = Object.entries(resources).filter(([,item]) => prohibited.has(item.Type));
if (foundProhibited.length) issues.push('out-of-scope resources: ' + foundProhibited.map(([name])=>name).join(', '));
const extraInstances = Object.entries(resources).filter(([name,item]) =>
  item.Type === 'AWS::EC2::Instance' && name !== 'WebServerInstance'
);
if (extraInstances.length) issues.push('unexpected EC2 instances: ' + extraInstances.map(([name])=>name).join(', '));
for (const [name,item] of Object.entries(resources)) {
  const tags = item.Properties?.Tags ?? [];
  if (['VPC','PublicSubnetAzA','PublicSubnetAzB','PrivateSubnetAzA','PrivateSubnetAzB','InternetGateway',
       'PublicRouteTable','PrivateRouteTableAzA','PrivateRouteTableAzB','PrivateS3Endpoint','WorkloadSecurityGroup',
       'WebServerSecurityGroup','WebServerRole','WebServerInstance'].includes(name)) {
    if (!tags.some(tag=>tag.Key==='PortfolioSequence' && tag.Value==='001')) {
      issues.push(name + ' must carry PortfolioSequence=001 for safe cleanup inventory');
    }
  }
}
if (/AKIA[0-9A-Z]{16}|-----BEGIN (RSA |EC )?PRIVATE KEY-----|gh[pousr]_[A-Za-z0-9_]{20,}/.test(JSON.stringify(template))) {
  issues.push('credential-like content found');
}

if (issues.length) {
  for (const issue of issues) console.error('FAIL:', issue);
  process.exit(1);
}
console.log('PASS: two-AZ network, subnet addressing, routing, S3 endpoint, deny-all baseline, optional SSM-managed web server, IMDSv2, release tags, and cost-scope controls.');
console.log('NOTE: structural validation only; AWS CloudFormation service-side validation remains a separate release gate.');
