[CmdletBinding()]
param(
    [string]$Profile = "",
    [string]$Region = "us-east-1"
)

$ErrorActionPreference = "Stop"

if (-not (Get-Command aws -ErrorAction SilentlyContinue)) {
    throw "AWS CLI v2 is required."
}
if (-not (Get-Command terraform -ErrorAction SilentlyContinue)) {
    throw "Terraform CLI 1.17.3 is required and must be available on PATH."
}

$terraformVersion = (& terraform version -json | ConvertFrom-Json).terraform_version
if ($terraformVersion -ne "1.17.3") {
    throw "Expected Terraform 1.17.3; found $terraformVersion."
}

$awsVersion = (& aws --version 2>&1 | Out-String).Trim()
Write-Host "AWS CLI: $awsVersion"
Write-Host "Terraform: $terraformVersion"
Write-Host "Region: $Region"

$awsArgs = @("sts", "get-caller-identity", "--region", $Region, "--query", "Arn", "--output", "text", "--cli-connect-timeout", "5", "--cli-read-timeout", "10")
if ($Profile -ne "") { $awsArgs += @("--profile", $Profile) }
$identity = & aws @awsArgs 2>$null
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($identity)) {
    throw "AWS authentication could not be verified. Authenticate the intended profile before planning or applying."
}

Write-Host "AWS identity check: PASS (identity value intentionally not displayed)."
