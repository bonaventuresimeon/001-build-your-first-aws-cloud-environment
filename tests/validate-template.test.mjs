/*
 * PURPOSE: verify the network architecture using Node's built-in test runner.
 * WHY: a source edit could accidentally alter CIDRs, route isolation, network
 * exposure, endpoint placement, or the cost scope.
 * FIXTURE: the committed CloudFormation JSON template.
 * SIDE EFFECTS: local file read only; no AWS CLI calls or cloud changes.
 * LIMIT: passing tests prove these structural assertions only, not AWS acceptance
 * or successful deployment into a live account.
 */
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
    'PublicSubnetAzAAssociation', 'PublicSubnetAzBAssociation',
    'PrivateRouteTableAzA', 'PrivateRouteTableAzB',
    'PrivateSubnetAzAAssociation', 'PrivateSubnetAzBAssociation',
    'PrivateS3Endpoint', 'WorkloadSecurityGroup'
  ]) assert.ok(resources[name], 'missing ' + name);
});

test('Availability Zones are explicit AWS parameters and must be distinct', () => {
  assert.equal(template.Parameters.AvailabilityZoneA.Type, 'AWS::EC2::AvailabilityZone::Name');
  assert.equal(template.Parameters.AvailabilityZoneB.Type, 'AWS::EC2::AvailabilityZone::Name');
  const assertion = template.Rules.DistinctAvailabilityZones.Assertions[0].Assert;
  assert.deepEqual(assertion, {
    'Fn::Not': [{
      'Fn::Equals': [
        {'Ref':'AvailabilityZoneA'},
        {'Ref':'AvailabilityZoneB'}
      ]
    }]
  });
});

test('four subnet CIDRs are distinct, non-overlapping, and match the VPC address plan', () => {
  assert.equal(resources.VPC.Properties.CidrBlock, '10.20.0.0/16');
  const expected = {
    PublicSubnetAzA:'10.20.1.0/24',
    PublicSubnetAzB:'10.20.2.0/24',
    PrivateSubnetAzA:'10.20.101.0/24',
    PrivateSubnetAzB:'10.20.102.0/24'
  };
  const cidrs = Object.entries(expected).map(([name,cidr]) => {
    assert.equal(resources[name].Properties.CidrBlock, cidr);
    return cidr;
  });
  assert.equal(new Set(cidrs).size, 4);
});

test('public and private subnets use the correct AZ parameters and do not auto-assign public IPv4', () => {
  assert.equal(resources.PublicSubnetAzA.Properties.AvailabilityZone.Ref, 'AvailabilityZoneA');
  assert.equal(resources.PrivateSubnetAzA.Properties.AvailabilityZone.Ref, 'AvailabilityZoneA');
  assert.equal(resources.PublicSubnetAzB.Properties.AvailabilityZone.Ref, 'AvailabilityZoneB');
  assert.equal(resources.PrivateSubnetAzB.Properties.AvailabilityZone.Ref, 'AvailabilityZoneB');
  for (const name of ['PublicSubnetAzA','PublicSubnetAzB','PrivateSubnetAzA','PrivateSubnetAzB']) {
    assert.equal(resources[name].Properties.MapPublicIpOnLaunch, false, name);
  }
});

test('public route table routes internet traffic through the Internet Gateway', () => {
  assert.equal(resources.PublicDefaultRoute.Properties.DestinationCidrBlock, '0.0.0.0/0');
  assert.equal(resources.PublicDefaultRoute.Properties.GatewayId.Ref, 'InternetGateway');
  assert.equal(resources.PublicDefaultRoute.Properties.RouteTableId.Ref, 'PublicRouteTable');
  assert.equal(resources.PublicSubnetAzAAssociation.Properties.RouteTableId.Ref, 'PublicRouteTable');
  assert.equal(resources.PublicSubnetAzBAssociation.Properties.RouteTableId.Ref, 'PublicRouteTable');
});

test('private subnets use separate route tables with no general internet route', () => {
  assert.equal(resources.PrivateSubnetAzAAssociation.Properties.RouteTableId.Ref, 'PrivateRouteTableAzA');
  assert.equal(resources.PrivateSubnetAzBAssociation.Properties.RouteTableId.Ref, 'PrivateRouteTableAzB');
  const routes = Object.values(resources).filter(r => r.Type === 'AWS::EC2::Route');
  assert.equal(routes.length, 1);
  assert.equal(routes[0].Properties.RouteTableId.Ref, 'PublicRouteTable');
});

test('S3 Gateway Endpoint is associated with both private route tables', () => {
  const endpoint = resources.PrivateS3Endpoint.Properties;
  assert.equal(endpoint.VpcEndpointType, 'Gateway');
  assert.ok(endpoint.ServiceName['Fn::Sub'].startsWith('com.amazonaws.'));
  assert.ok(endpoint.ServiceName['Fn::Sub'].endsWith('.s3'));
  assert.deepEqual(
    new Set(endpoint.RouteTableIds.map(x => x.Ref)),
    new Set(['PrivateRouteTableAzA','PrivateRouteTableAzB'])
  );
});

test('workload security group denies ingress and egress by default', () => {
  assert.deepEqual(resources.WorkloadSecurityGroup.Properties.SecurityGroupIngress, []);
  assert.deepEqual(resources.WorkloadSecurityGroup.Properties.SecurityGroupEgress, []);
});

test('foundation excludes compute, managed databases, and paid network appliances', () => {
  const types = Object.values(resources).map(r=>r.Type);
  for (const prohibited of [
    'AWS::EC2::Instance','AWS::EC2::NatGateway','AWS::RDS::DBInstance',
    'AWS::ElasticLoadBalancingV2::LoadBalancer','AWS::EC2::EIP'
  ]) assert.ok(!types.includes(prohibited), 'unexpected ' + prohibited);
  assert.ok(!Object.values(resources).some(r =>
    r.Type==='AWS::EC2::VPCEndpoint' && r.Properties.VpcEndpointType!=='Gateway'
  ));
});

test('clean-up inventory tags exist on billable and persistent network resources', () => {
  for (const name of [
    'VPC','PublicSubnetAzA','PublicSubnetAzB','PrivateSubnetAzA','PrivateSubnetAzB',
    'InternetGateway','PublicRouteTable','PrivateRouteTableAzA','PrivateRouteTableAzB',
    'PrivateS3Endpoint','WorkloadSecurityGroup'
  ]) {
    assert.ok(resources[name].Properties.Tags.some(t=>t.Key==='PortfolioSequence' && t.Value==='001'), name);
  }
});
