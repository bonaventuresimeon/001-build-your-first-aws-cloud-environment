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

test('optional web server is disabled by default and requires explicit opt-in', () => {
  assert.equal(template.Parameters.EnableWebServer.Type, 'String');
  assert.equal(template.Parameters.EnableWebServer.Default, 'false');
  assert.deepEqual(new Set(template.Parameters.EnableWebServer.AllowedValues), new Set(['true','false']));
  assert.deepEqual(template.Conditions.CreateWebServer, {
    'Fn::Equals': [{'Ref':'EnableWebServer'},'true']
  });
  for (const name of [
    'WebServerSecurityGroup','WebServerRole','WebServerInstanceProfile','WebServerInstance'
  ]) assert.equal(resources[name].Condition, 'CreateWebServer', name);
  assert.equal(template.Parameters.WebServerInstanceType.Default, 't3.micro');
  assert.deepEqual(new Set(template.Parameters.WebServerInstanceType.AllowedValues), new Set(['t3.micro','t3.small']));
  assert.equal(template.Parameters.AmazonLinux2023AmiId.Type, 'AWS::SSM::Parameter::Value<AWS::EC2::Image::Id>');
  assert.ok(template.Parameters.AmazonLinux2023AmiId.Default.includes('/aws/service/ami-amazon-linux-latest/'));
});

test('optional web server allows only public HTTP ingress and HTTPS egress, never SSH', () => {
  const rules = resources.WebServerSecurityGroup.Properties;
  assert.deepEqual(rules.SecurityGroupIngress, [{
    IpProtocol:'tcp',FromPort:80,ToPort:80,CidrIp:'0.0.0.0/0',
    Description:'Public HTTP access to the beginner demonstration page.'
  }]);
  assert.deepEqual(rules.SecurityGroupEgress, [{
    IpProtocol:'tcp',FromPort:443,ToPort:443,CidrIp:'0.0.0.0/0',
    Description:'Outbound HTTPS for Systems Manager Session Manager and operating-system package access.'
  }]);
  assert.equal(rules.VpcId.Ref,'VPC');
  assert.ok(!JSON.stringify(rules.SecurityGroupIngress).includes('"FromPort": 22'));
});

test('optional web server uses an EC2 role and instance profile for Systems Manager', () => {
  const role = resources.WebServerRole.Properties;
  assert.equal(role.AssumeRolePolicyDocument.Statement[0].Principal.Service,'ec2.amazonaws.com');
  assert.ok(role.ManagedPolicyArns.some(x => x['Fn::Sub'].includes('AmazonSSMManagedInstanceCore')));
  assert.deepEqual(resources.WebServerInstanceProfile.Properties.Roles,[{Ref:'WebServerRole'}]);
  assert.equal(resources.WebServerInstance.Properties.IamInstanceProfile.Ref,'WebServerInstanceProfile');
});

test('optional web server is a hardened Amazon Linux demo instance in public subnet A', () => {
  const instance = resources.WebServerInstance.Properties;
  assert.equal(instance.ImageId.Ref,'AmazonLinux2023AmiId');
  assert.equal(instance.InstanceType.Ref,'WebServerInstanceType');
  assert.equal(instance.NetworkInterfaces.length,1);
  assert.equal(instance.NetworkInterfaces[0].SubnetId.Ref,'PublicSubnetAzA');
  assert.equal(instance.NetworkInterfaces[0].AssociatePublicIpAddress,true);
  assert.deepEqual(instance.NetworkInterfaces[0].GroupSet,[{Ref:'WebServerSecurityGroup'}]);
  assert.equal(instance.MetadataOptions.HttpTokens,'required');
  assert.equal(instance.MetadataOptions.HttpPutResponseHopLimit,1);
  assert.equal(instance.MetadataOptions.HttpEndpoint,'enabled');
  assert.equal(instance.CreditSpecification.CpuCredits,'standard');
  assert.equal(instance.PropagateTagsToVolumeOnCreation,true);
  assert.deepEqual(instance.BlockDeviceMappings[0].Ebs,{
    VolumeSize:8,VolumeType:'gp3',Encrypted:true,DeleteOnTermination:true
  });
  const userData = instance.UserData['Fn::Base64']['Fn::Sub'];
  assert.ok(userData.includes('dnf install -y httpd'));
  assert.ok(userData.includes('systemctl enable --now amazon-ssm-agent'));
  assert.ok(userData.includes('systemctl enable httpd'));
  assert.ok(userData.includes('systemctl start httpd'));
  assert.ok(template.Outputs.WebServerInstanceId.Condition === 'CreateWebServer');
  assert.ok(template.Outputs.WebServerPublicIp.Condition === 'CreateWebServer');
  assert.ok(template.Outputs.WebServerURL.Condition === 'CreateWebServer');
});

test('environment excludes NAT, managed databases, load balancers, Elastic IPs, and extra compute', () => {
  const types = Object.values(resources).map(r=>r.Type);
  for (const prohibited of [
    'AWS::EC2::NatGateway','AWS::RDS::DBInstance',
    'AWS::ElasticLoadBalancingV2::LoadBalancer','AWS::EC2::EIP'
  ]) assert.ok(!types.includes(prohibited), 'unexpected ' + prohibited);
  assert.equal(Object.values(resources).filter(r=>r.Type==='AWS::EC2::Instance').length,1);
  assert.ok(!Object.values(resources).some(r =>
    r.Type==='AWS::EC2::VPCEndpoint' && r.Properties.VpcEndpointType!=='Gateway'
  ));
});

test('clean-up inventory tags exist on base and optional billable resources', () => {
  for (const name of [
    'VPC','PublicSubnetAzA','PublicSubnetAzB','PrivateSubnetAzA','PrivateSubnetAzB',
    'InternetGateway','PublicRouteTable','PrivateRouteTableAzA','PrivateRouteTableAzB',
    'PrivateS3Endpoint','WorkloadSecurityGroup','WebServerSecurityGroup','WebServerRole','WebServerInstance'
  ]) {
    assert.ok(resources[name].Properties.Tags.some(t=>t.Key==='PortfolioSequence' && t.Value==='001'), name);
  }
});
