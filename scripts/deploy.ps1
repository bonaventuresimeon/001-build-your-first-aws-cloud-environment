[CmdletBinding()]
param(
  [Parameter(Mandatory=$true)][ValidatePattern('^[a-z0-9-]{3,128}$')][string]$StackName,
  [Parameter(Mandatory=$true)][string]$Region,
  [switch]$DeployDemoInstance,
  [switch]$Execute,
  [switch]$AcknowledgePotentialCharges
)
$ErrorActionPreference = 'Stop'
if ($StackName -notmatch '^capstone-001-[a-z0-9-]+$') { throw 'StackName must begin with capstone-001-.' }
$template = Join-Path $PSScriptRoot '..\infra\network-baseline.json'
if (-not (Test-Path $template)) { throw "Template not found: $template" }
$parsed = Get-Content -Raw $template | ConvertFrom-Json
if ($parsed.Parameters.DeployDemoInstance.Default -ne 'false') { throw 'Safety check failed: EC2 must default to disabled.' }
if (-not (Get-Command aws -ErrorAction SilentlyContinue)) { throw 'AWS CLI v2 is required.' }
if (-not $Execute) {
  Write-Host 'DRY RUN ONLY. No AWS resources will be created.'
  Write-Host "Stack: $StackName | Region: $Region | EC2: $([bool]$DeployDemoInstance)"
  Write-Host 'A real deployment requires -Execute -AcknowledgePotentialCharges.'
  exit 0
}
if (-not $AcknowledgePotentialCharges) { throw 'Explicit cost acknowledgement is required before deployment.' }
$identity = & aws sts get-caller-identity --query Arn --output text --region $Region
if ($LASTEXITCODE -ne 0 -or -not $identity) { throw 'AWS identity check failed. Configure a secure AWS SSO/profile session first.' }
Write-Host "Authenticated identity: $identity"
Write-Warning 'CloudFormation has no service charge, but deployed AWS resources may be billed. Budgets are alerts, not spending caps.'
if ($DeployDemoInstance) {
  Write-Warning 'EC2 is enabled. Compute, EBS storage, public IPv4, and data transfer may incur charges.'
  $value = 'true'
} else { $value = 'false' }
$resolved = (Resolve-Path $template).Path
& aws cloudformation validate-template --template-body "file://$resolved" --region $Region
if ($LASTEXITCODE -ne 0) { throw 'AWS CloudFormation validation failed; deployment stopped.' }
& aws cloudformation deploy --template-file $resolved --stack-name $StackName --region $Region --capabilities CAPABILITY_IAM --parameter-overrides "DeployDemoInstance=$value" "InstanceType=t3.micro" --tags Project=001 Track=CloudEngineering
if ($LASTEXITCODE -ne 0) { throw 'CloudFormation deployment failed. Inspect stack events before retrying.' }
Write-Host 'Deployment command completed. Verify stack outputs and resources in the AWS Console.'
