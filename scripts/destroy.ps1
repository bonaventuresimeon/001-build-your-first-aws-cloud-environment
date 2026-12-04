[CmdletBinding()]
param(
    [string]$Profile = "",
    [string]$Region = "us-east-1"
)

$ErrorActionPreference = "Stop"
& (Join-Path $PSScriptRoot "preflight.ps1") -Profile $Profile -Region $Region

if ($Profile -ne "") { $env:TF_VAR_aws_profile = $Profile }
$env:TF_VAR_aws_region = $Region

$confirmation = Read-Host "This destroys the Terraform-managed lab. Type DESTROY-001 to continue"
if ($confirmation -cne "DESTROY-001") { throw "Destroy cancelled." }

& terraform destroy -input=false -auto-approve
if ($LASTEXITCODE -ne 0) { throw "terraform destroy failed." }
Write-Host "Destroy command completed. Verify resource deletion in AWS."
