[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
$terraformFiles = @(Get-ChildItem -Path . -Filter "*.tf" -File -Recurse | Where-Object { $_.FullName -notmatch "[\\/]\.terraform[\\/]" })
if ($terraformFiles.Count -eq 0) { throw "No Terraform source files found." }

$source = ($terraformFiles | ForEach-Object { Get-Content -LiteralPath $_.FullName -Raw }) -join "`n"
$forbidden = @(
    'resource\s+"aws_nat_gateway"',
    'resource\s+"aws_instance"',
    'resource\s+"aws_eip"',
    'resource\s+"aws_lb"',
    'resource\s+"aws_db_instance"',
    'resource\s+"aws_vpc_endpoint"'
)
foreach ($pattern in $forbidden) {
    if ($source -match $pattern) { throw "Cost-policy violation: found forbidden resource pattern $pattern." }
}

Write-Host "Static cost policy checks: PASS"
