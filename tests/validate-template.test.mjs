import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const template = JSON.parse(readFileSync(new URL('../infra/network-baseline.json', import.meta.url), 'utf8'));
const resources = template.Resources;

test('CloudFormation envelope and multi-AZ network resources exist', () => {
  assert.equal(template.AWSTemplateFormatVersion, '2010-09-09');
  for (const name of [
    'VPC', 'InternetGateway', 'AttachInternetGateway',
    'PublicSubnetAzA', 'PublicSubnetAzB', 'PrivateSubnetAzA', 'PrivateSubnetAzB',
    'PublicRouteTable', 'PublicDefaultRoute',
    'PrivateRouteTableAzA', 'PrivateRouteTableAzB',
    'PrivateS3Endpoint', 'WorkloadSecurityGroup'
  ]) assert.ok(resources[name], 'missing ' + name);
});

test('public and private subnets span two distinct AZ indexes without auto public IPv4', () => {
  const azA = resources.PublicSubnetAzA.Properties.AvailabilityZone['Fn::Select'];
  const azB = resources.PublicSubnetAzB.Properties.AvailabilityZone['Fn::Select'];
  assert.equal(azA[0], 0);
  assert.equal(azB[0], 1);
  assert.deepEqual(resources.PrivateSubnetAzA.Properties.AvailabilityZone, resources.PublicSubnetAzA.Properties.AvailabilityZone);
  assert.deepEqual(resources.PrivateSubnetAzB.Properties.AvailabilityZone, resources.PublicSubnetAzB.Properties.AvailabilityZone);
  for (const name of ['PublicSubnetAzA','PublicSubnetAzB','PrivateSubnetAzA','PrivateSubnetAzB']) {
    assert.equal(resources[name].Properties.MapPublicIpOnLaunch, false);
  }
});

test('private route tables have no general internet default route', () => {
  assert.equal(resources.PublicDefaultRoute.Properties.DestinationCidrBlock, '0.0.0.0/0');
  assert.equal(resources.PublicDefaultRoute.Properties.GatewayId.Ref, 'InternetGateway');
  for (const routeTable of ['PrivateRouteTableAzA','PrivateRouteTableAzB']) {
    const defaultRoute = Object.values(resources).find(resource =>
      resource.Type === 'AWS::EC2::Route' &&
      resource.Properties?.RouteTableId?.Ref === routeTable &&
      resource.Properties?.DestinationCidrBlock === '0.0.0.0/0'
    );
    assert.equal(defaultRoute, undefined);
  }
});

test('S3 gateway endpoint is associated with both private route tables', () => {
  assert.equal(resources.PrivateS3Endpoint.Properties.VpcEndpointType, 'Gateway');
  assert.deepEqual(
    resources.PrivateS3Endpoint.Properties.RouteTableIds.map(item => item.Ref).sort(),
    ['PrivateRouteTableAzA','PrivateRouteTableAzB']
  );
});

test('workload security group starts with default-deny ingress and egress', () => {
  assert.deepEqual(resources.WorkloadSecurityGroup.Properties.SecurityGroupIngress, []);
  assert.deepEqual(resources.WorkloadSecurityGroup.Properties.SecurityGroupEgress, []);
});

test('network foundation provisions no compute, NAT, database, load balancer, or Elastic IP', () => {
  const prohibited = ['AWS::EC2::NatGateway','AWS::EC2::Instance','AWS::RDS::DBInstance','AWS::ElasticLoadBalancingV2::LoadBalancer','AWS::EC2::EIP'];
  assert.equal(Object.values(resources).some(resource => prohibited.includes(resource.Type)), false);
});

test('subnet CIDRs are distinct and contained within the VPC range', () => {
  assert.equal(resources.VPC.Properties.CidrBlock, '10.20.0.0/16');
  assert.equal(resources.PublicSubnetAzA.Properties.CidrBlock, '10.20.1.0/24');
  assert.equal(resources.PublicSubnetAzB.Properties.CidrBlock, '10.20.2.0/24');
  assert.equal(resources.PrivateSubnetAzA.Properties.CidrBlock, '10.20.101.0/24');
  assert.equal(resources.PrivateSubnetAzB.Properties.CidrBlock, '10.20.102.0/24');
});

test('all taggable network resources carry the release ownership tag', () => {
  for (const [name, resource] of Object.entries(resources)) {
    if (Array.isArray(resource.Properties?.Tags)) {
      const tags = Object.fromEntries(resource.Properties.Tags.map(tag=>[tag.Key,tag.Value]));
      assert.equal(tags.ReleaseId, 'aws-network-foundation-001', name + ' release tag');
    }
  }
});

test('template contains no obvious committed credentials', () => {
  assert.ok(!JSON.stringify(template).match(/AKIA[0-9A-Z]{16}|AWS_SECRET_ACCESS_KEY|-----BEGIN .*PRIVATE KEY-----|gh[pousr]_[A-Za-z0-9_]{20,}/i));
});
