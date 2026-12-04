import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const path = fileURLToPath(new URL('../infra/network-baseline.json', import.meta.url));
let template;
try {
  template = JSON.parse(readFileSync(path, 'utf8'));
} catch (error) {
  console.error('FAIL: invalid JSON template: ' + error.message);
  process.exit(1);
}
const required = ['VPC','PublicSubnet','PrivateSubnet','InternetGateway','AttachInternetGateway','PublicRouteTable','PublicDefaultRoute','PrivateRouteTable','PrivateS3Endpoint','WorkloadSecurityGroup'];
const missing = required.filter(name => !template.Resources?.[name]);
const ingress = template.Resources?.WorkloadSecurityGroup?.Properties?.SecurityGroupIngress;
const issues = [];
if (template.AWSTemplateFormatVersion !== '2010-09-09') issues.push('unexpected CloudFormation version');
if (missing.length) issues.push('missing resources: ' + missing.join(', '));
if (!Array.isArray(ingress) || ingress.length !== 0) issues.push('security group must have no ingress rules');
if (template.Parameters?.DeployWorkloadInstance?.Default !== 'false') issues.push('optional EC2 workload must default to disabled');
if (template.Resources?.WorkloadInstance?.Condition !== 'DeployInstance') issues.push('optional EC2 workload must be conditional');
if (template.Resources?.WorkloadInstance?.Properties?.MetadataOptions?.HttpTokens !== 'required') issues.push('IMDSv2 must be required');
if (/AKIA[0-9A-Z]{16}|-----BEGIN (RSA |EC )?PRIVATE KEY-----|gh[pousr]_[A-Za-z0-9_]{20,}/.test(JSON.stringify(template))) issues.push('credential-like content found');
if (issues.length) {
  for (const issue of issues) console.error('FAIL: ' + issue);
  process.exit(1);
}
console.log('PASS: JSON parsed; ' + Object.keys(template.Resources).length + ' resources; no ingress; EC2 disabled by default; IMDSv2 required.');
console.log('NOTE: template-specific structural check only; not AWS CloudFormation service-side validation.');
