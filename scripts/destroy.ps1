[CmdletBinding()]
param(
  [Parameter(Mandatory=$true)][ValidatePattern('^capstone-001-[a-z0-9-]+$')][string]$StackName,
  [Parameter(Mandatory=$true)][string]$Region,
  [switch]$ConfirmStackDeletion
)
$ErrorActionPreference = 'Stop'
if (-not $ConfirmStackDeletion) {
  Write-Host "No action taken. Re-run with -ConfirmStackDeletion to delete stack $StackName in $Region."
  exit 0
}
$identity = & aws sts get-caller-identity --query Arn --output text --region $Region
if ($LASTEXITCODE -ne 0 -or -not $identity) { throw 'AWS identity check failed; no deletion attempted.' }
Write-Warning "Deleting CloudFormation stack $StackName in $Region as $identity"
& aws cloudformation delete-stack --stack-name $StackName --region $Region
if ($LASTEXITCODE -ne 0) { throw 'Delete-stack request failed.' }
& aws cloudformation wait stack-delete-complete --stack-name $StackName --region $Region
if ($LASTEXITCODE -ne 0) { throw 'Stack deletion did not complete. Inspect CloudFormation events and remaining resources.' }
Write-Host 'Stack deletion completed. Independently check for orphaned resources and ongoing charges.'
