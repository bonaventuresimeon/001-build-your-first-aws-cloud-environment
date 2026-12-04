$ErrorActionPreference = 'Continue'
$checks = @(
  @{Name='AWS CLI';Command='aws'},
  @{Name='Git';Command='git'},
  @{Name='Node.js';Command='node'}
)
foreach ($item in $checks) {
  $cmd = Get-Command $item.Command -ErrorAction SilentlyContinue
  if ($cmd) { Write-Host "PASS $($item.Name): $($cmd.Source)" } else { Write-Host "MISSING $($item.Name)" }
}
Write-Host 'AWS credentials are not printed or inspected. Verify an approved session with aws sts get-caller-identity.'
Write-Host 'Docker and Terraform are optional for this CloudFormation-first implementation.'
