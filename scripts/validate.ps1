[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

function Invoke-Terraform {
    param([string[]]$Arguments)
    & terraform @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "terraform $($Arguments -join ' ') failed with exit code $LASTEXITCODE."
    }
}

Invoke-Terraform -Arguments @("fmt", "-check", "-recursive")
Invoke-Terraform -Arguments @("init", "-backend=false", "-input=false")
Invoke-Terraform -Arguments @("validate")
Invoke-Terraform -Arguments @("test")

Write-Host "Terraform validation and mocked tests: PASS"
