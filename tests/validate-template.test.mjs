import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const template = JSON.parse(readFileSync(new URL('../infra/network-baseline.json', import.meta.url), 'utf8'));
const resources = template.Resources;

test('network foundation contains the complete required resource set', () => {
  assert.equal(template.AWSTemplateFormatVersion, '2010-09-09');
  for (const name of [
    'VPC', 'PublicSubnetAzA', 'PublicSubnetAzB', 'PrivateSubnetAzA', 'PrivateSubnetAzB',
    'InternetGateway', 'AttachInternetGateway', 'PublicRouteTable', 'PublicDefaultRoute',
    'PrivateRouteTableAzA', 'PrivateRouteTableAzB', 'PrivateS3Endpoint', 'WorkloadSecurityGroup'
  ]) assert.ok(resources[name], 'missing ' + name);
});

test('four subnet CIDRs are distinct and match the intended address plan', () => {
  assert.equal(resources.VPC.Properties.CidrBlock, '10.20.0.0/16');
  const ranges = [
    resources.PublicSubnetAzA.Properties.CidrBlock,
    resources.PublicSubnetAzB.Properties.CidrBlock,
    resources.PrivateSubnetAzA.Properties.CidrBlock,
    resources.PrivateSubnetAzB.Properties.CidrBlock
  ];
  assert.deepEqual(ranges, ['10.20.1.0/24', '10.20.2.0/24', '10.20.101.0/24', '10.20.102.0/24']);
  assert.equal(new Set(ranges).size, 4);
});

test('public and private subnets span two distinct Availability Zones', () => {
  assert.deepEqual(resources.PublicSubnetAzA.Properties.AvailabilityZone['Fn::Select'], [0, {'Fn::GetAZs': ''}]);
  assert.deepEqual(resources.PublicSubnetAzB.Properties.AvailabilityZone['Fn::Select'], [1, {'Fn::GetAZs': ''}]);
  assert.deepEqual(resources.PrivateSubnetAzA.Properties.AvailabilityZone['Fn::Select'], [0, {'Fn::GetAZs': ''}]);
  assert.deepEqual(resources.PrivateSubnetAzB.Properties.AvailabilityZone['Fn::Select'], [1, {'Fn::GetAZs': ''}]);
  assert.equal(resources.PublicSubnetAzA.Properties.MapPublicIpOnLaunch, true);
  assert.equal(resources.PublicSubnetAzB.Properties.MapPublicIpOnLaunch, true);
  assert.equal(resources.PrivateSubnetAzA.Properties.MapPublicIpOnLaunch, false);
  assert.equal(resources.PrivateSubnetAzB.Properties.MapPublicIpOnLaunch, false);
});

test('public route table sends IPv4 internet traffic through the Internet Gateway', () => {
  assert.equal(resources.PublicDefaultRoute.Properties.DestinationCidrBlock, '0.0.0.0/0');
  assert.equal(resources.PublicDefaultRoute.Properties.GatewayId.Ref, 'InternetGateway');
  assert.equal(resources.PublicDefaultRoute.Properties.RouteTableId.Ref, 'PublicRouteTable');
  assert.equal(resources.PublicSubnetAzAAssociation.Properties.RouteTableId.Ref, 'PublicRouteTable');
  assert.equal(resources.PublicSubnetAzBAssociation.Properties.RouteTableId.Ref, 'PublicRouteTable');
});

test('private subnets use separate route tables with no general internet default route', () => {
  assert.equal(resources.PrivateSubnetAzAAssociation.Properties.RouteTableId.Ref, 'PrivateRouteTableAzA');
  assert.equal(resources.PrivateSubnetAzBAssociation.Properties.RouteTableId.Ref, 'PrivateRouteTableAzB');
  const internetRoutes = Object.values(resources).filter(r => r.Type === 'AWS::EC2::Route');
  assert.equal(internetRoutes.length, 1);
  assert.equal(internetRoutes[0].Properties.RouteTableId.Ref, 'PublicRouteTable');
});

test('S3 gateway endpoint is associated with both private route tables', () => {
  const endpoint = resources.PrivateS3Endpoint.Properties;
  assert.equal(endpoint.VpcEndpointType, 'Gateway');
  assert.ok(endpoint.ServiceName['Fn::Sub'].startsWith('com.amazonaws.'));
  assert.ok(endpoint.ServiceName['Fn::Sub'].endsWith('.s3'));
  assert.deepEqual(new Set(endpoint.RouteTableIds.map(x => x.Ref)), new Set(['PrivateRouteTableAzA', 'PrivateRouteTableAzB']));
});

test('workload security group denies ingress and egress until application rules are added', () => {
  assert.deepEqual(resources.WorkloadSecurityGroup.Properties.SecurityGroupIngress, []);
  assert.deepEqual(resources.WorkloadSecurityGroup.Properties.SecurityGroupEgress, []);
});

test('foundation excludes compute and paid network appliances', () => {
  const resourceTypes = Object.values(resources).map(r => r.Type);
  for (const prohibited of [
    'AWS::EC2::Instance', 'AWS::EC2::NatGateway', 'AWS::RDS::DBInstance',
    'AWS::ElasticLoadBalancingV2::LoadBalancer', 'AWS::EC2::EIP'
  ]) assert.ok(!resourceTypes.includes(prohibited), 'unexpected resource type: ' + prohibited);
  assert.ok(!Object.values(resources).some(r => r.Type === 'AWS::EC2::VPCEndpoint' && r.Properties.VpcEndpointType !== 'Gateway'));
});
