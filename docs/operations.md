# Operations and troubleshooting

## Deployment workflow
1. Run the local validator and test suite.
2. Confirm AWS CLI identity using temporary credentials.
3. Confirm Region, budget notifications, permissions, and pricing.
4. Run the deployment script without -Execute to inspect its dry-run summary.
5. Only after explicit cost approval, run with -Execute and -AcknowledgePotentialCharges.
6. If enabling EC2, add -DeployDemoInstance and verify it is registered as a managed node in Systems Manager.
7. Record actual stack outputs, events, and screenshots in evidence/, redacting account identifiers.

## Cleanup
Run scripts/destroy.ps1 with the exact stack name and Region, then -ConfirmStackDeletion. Verify stack deletion completed and inspect the account for resources not managed by the stack. Check billing after cleanup because metering and billing data can be delayed.

## Troubleshooting
- NoCredentials: configure an approved AWS SSO/profile session; never paste credentials into the repository.
- AccessDenied: identify the denied action from CloudFormation events and grant only the minimum missing permission.
- InsufficientFreeAddressesInSubnet: choose a non-overlapping CIDR with enough host addresses.
- Expired token: refresh the temporary session and check stack state before retrying.
- EC2 not visible in Systems Manager: confirm instance role, SSM Agent, DNS/HTTPS egress, and Region.
- Stack rollback: inspect CloudFormation events before making changes; do not repeatedly redeploy blindly.

## Evidence integrity
Capture actual command output and screenshots from the user's environment. Redact account IDs, public IPs, email addresses, and other sensitive identifiers. Never create illustrative screenshots and label them as execution evidence.
