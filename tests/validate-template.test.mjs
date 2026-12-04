import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const template = JSON.parse(readFileSync(new URL('../infra/network-baseline.json', import.meta.url), 'utf8'));
const resources = template.Resources;

test('CloudFormation envelope and multi-AZ network resources exist', () => {
  assert.equal(template.AWSTemplateFormatVersion, '2010-09-09');
  for (const name of [
    'VPC', 'InternetGateway', 'AttachInternetGateway',
    'PublicSubnetA', 'PublicSubnetB', 'PrivateSubnetA', 'PrivateSubnetB',
    'PublicRouteTable', 'PublicDefaultRoute',
    'PrivateRouteTableA', 'PrivateRouteTableB',
    'PrivateS3GatewayEndpoint', 'WorkloadSecurityGroup'
  ]) assert.ok(resources[name], 'missing ' + name);
});

test('public and private subnets are spread across two distinct AZ indexes', () => {
  const azA = resources.PublicSubnetA.Properties.AvailabilityZone['Fn::Select'];
  const azB = resources.PublicSubnetB.Properties.AvailabilityZone['Fn::Select'];
  assert.equal(azA[0], 0);
  assert.equal(azB[0], 1);
  assert.deepEqual(resources.PrivateSubnetA.Properties.AvailabilityZone, resources.PublicSubnetA.Properties.AvailabilityZone);
  assert.deepEqual(resources.PrivateSubnetB.Properties.AvailabilityZone, resources.PublicSubnetB.Properties.AvailabilityZone);
  for (const name of ['PublicSubnetA', 'PublicSubnetB', 'PrivateSubnetA', 'PrivateSubnetB']) {
    assert.equal(resources[name].Properties.MapPublicIpOnLaunch, false);
  }
});

test('private route tables have no general internet default route', () => {
  assert.equal(resources.PublicDefaultRoute.Properties.DestinationCidrBlock, '0.0.0.0/0');
  assert.equal(resources.PublicDefaultRoute.Properties.GatewayId.Ref, 'InternetGateway');
  for (const routeTable of ['PrivateRouteTableA', 'PrivateRouteTableB']) {
    const defaultRoute = Object.values(resources).find(resource =>
      resource.Type === 'AWS::EC2::Route' &&
      resource.Properties?.RouteTableId?.Ref === routeTable &&
      resource.Properties?.DestinationCidrBlock === '0.0.0.0/0'
    );
    assert.equal(defaultRoute, undefined);
  }
});

test('S3 gateway endpoint is associated with both private route tables', () => {
  assert.equal(resources.PrivateS3GatewayEndpoint.Properties.VpcEndpointType, 'Gateway');
  assert.deepEqual(
    resources.PrivateS3GatewayEndpoint.Properties.RouteTableIds.map(item => item.Ref).sort(),
    ['PrivateRouteTableA', 'PrivateRouteTableB']
  );
});

test('workload security group starts with default-deny ingress and egress', () => {
  assert.deepEqual(resources.WorkloadSecurityGroup.Properties.SecurityGroupIngress, []);
  assert.deepEqual(resources.WorkloadSecurityGroup.Properties.SecurityGroupEgress, []);
});

test('network foundation provisions no compute or recurring NAT infrastructure', () => {
  const prohibited = ['AWS::EC2::NatGateway', 'AWS::EC2::Instance', 'AWS::RDS::DBInstance', 'AWS::ElasticLoadBalancingV2::LoadBalancer'];
  assert.equal(Object.values(resources).some(resource => prohibited.includes(resource.Type)), false);
});

test('network CIDRs are distinct and contained within the VPC range', () => {
  assert.equal(resources.VPC.Properties.CidrBlock, '10.20.0.0/16');
  assert.equal(resources.PublicSubnetA.Properties.CidrBlock, '10.20.0.0/24');
  assert.equal(resources.PublicSubnetB.Properties.CidrBlock, '10.20.1.0/24');
  assert.equal(resources.PrivateSubnetA.Properties.CidrBlock, '10.20.16.0/20');
  assert.equal(resources.PrivateSubnetB.Properties.CidrBlock, '10.20.32.0/20');
});

test('template contains no obvious committed credentials', () => {
  assert.ok(!JSON.stringify(template).match(/AKIA[0-9A-Z]{16}|AWS_SECRET_ACCESS_KEY|-----BEGIN .*PRIVATE KEY-----|gh[pousr]_[A-Za-z0-9_]{20,}/i));
});
