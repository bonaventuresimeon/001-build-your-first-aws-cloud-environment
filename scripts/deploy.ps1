[CmdletBinding()]
param(
    [string]$Profile = "",
    [string]$Region = "us-east-1",
    [switch]$Apply
)

$ErrorActionPreference = "Stop"
& (Join-Path $PSScriptRoot "preflight.ps1") -Profile $Profile -Region $Region
& (Join-Path $PSScriptRoot "policy-check.ps1")

if ($Profile -ne "") { $env:TF_VAR_aws_profile = $Profile }
$env:TF_VAR_aws_region = $Region

& terraform init -input=false
if ($LASTEXITCODE -ne 0) { throw "terraform init failed." }

New-Item -ItemType Directory -Force -Path "artifacts" | Out-Null
$planPath = Join-Path (Get-Location) "artifacts\project-001.tfplan"
& terraform plan -input=false -out=$planPath
if ($LASTEXITCODE -ne 0) { throw "terraform plan failed." }

if (-not $Apply) {
    Write-Host "Plan saved to $planPath. No infrastructure was created."
    Write-Host "To apply deliberately, rerun with -Apply."
    exit 0
}

$confirmation = Read-Host "This creates AWS resources. Type APPLY-001 to continue"
if ($confirmation -cne "APPLY-001") { throw "Apply cancelled; no infrastructure was created." }

& terraform apply -input=false $planPath
if ($LASTEXITCODE -ne 0) { throw "terraform apply failed." }
Write-Host "Apply completed. Verify resources and capture sanitised evidence."
