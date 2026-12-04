import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const template = JSON.parse(readFileSync(new URL('../infra/network-baseline.json', import.meta.url), 'utf8'));
const resources = template.Resources;

test('template envelope and required network resources exist', () => {
  assert.equal(template.AWSTemplateFormatVersion, '2010-09-09');
  for (const name of ['VPC','PublicSubnet','PrivateSubnet','InternetGateway','AttachInternetGateway','PublicRouteTable','PublicDefaultRoute','PrivateRouteTable','PrivateS3Endpoint']) assert.ok(resources[name], 'missing ' + name);
});

test('private subnet has no general internet route', () => {
  assert.equal(resources.PublicDefaultRoute.Properties.DestinationCidrBlock, '0.0.0.0/0');
  assert.equal(resources.PublicDefaultRoute.Properties.GatewayId.Ref, 'InternetGateway');
  assert.equal(resources.PrivateSubnet.Properties.MapPublicIpOnLaunch, false);
  assert.ok(!Object.values(resources).some(r => r.Type === 'AWS::EC2::NatGateway'));
});

test('EC2 is opt-in, SSM-managed, and has no inbound rules', () => {
  assert.equal(template.Parameters.DeployWorkloadInstance.Default, 'false');
  assert.equal(resources.WorkloadInstance.Condition, 'DeployInstance');
  assert.equal(resources.WorkloadInstanceRole.Condition, 'DeployInstance');
  assert.equal(resources.WorkloadInstance.Properties.MetadataOptions.HttpTokens, 'required');
  assert.ok(resources.WorkloadInstanceRole.Properties.ManagedPolicyArns.includes('arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore'));
  assert.deepEqual(resources.WorkloadSecurityGroup.Properties.SecurityGroupIngress, []);
  assert.ok(!JSON.stringify(template).match(/AWS_ACCESS_KEY_ID|aws_secret_access_key|-----BEGIN .*PRIVATE KEY-----/i));
});

test('private subnet has an S3 gateway endpoint route-table association', () => {
  assert.equal(resources.PrivateS3Endpoint.Properties.VpcEndpointType, 'Gateway');
  assert.ok(resources.PrivateS3Endpoint.Properties.RouteTableIds.some(x => x.Ref === 'PrivateRouteTable'));
});

test('subnet CIDRs are contained within the fixed VPC range', () => {
  assert.equal(resources.VPC.Properties.CidrBlock, '10.20.0.0/16');
  assert.equal(resources.PublicSubnet.Properties.CidrBlock, '10.20.1.0/24');
  assert.equal(resources.PrivateSubnet.Properties.CidrBlock, '10.20.2.0/24');
  assert.equal(Object.hasOwn(template.Parameters, 'VpcCidr'), false);
});
