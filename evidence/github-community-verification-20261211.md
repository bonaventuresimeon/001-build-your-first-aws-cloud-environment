# GitHub community and sponsorship verification - 2026-12-11

## Repository scope and observation

Repository: https://github.com/bonaventuresimeon/001-build-your-first-aws-cloud-environment
Observed in the signed-in Firefox session on December 11, 2026.
Active project branch at the start of this evidence update: work/001-first-aws-environment-20261211
Starting branch commit: e560c471ac8ba4ed428bd11f42b57253c941dc38

## GitHub Sponsors approval

The signed-in GitHub Sponsors dashboard showed the green approval message:

> Your GitHub Sponsors profile was approved and is now public.

The public profile route shown by Firefox is:
https://github.com/sponsors/bonaventuresimeon

The profile page rendered the name, username, location, and the open-source support introduction. The profile page screenshot is an authenticated owner preview and visibly displays the preview banner. A separate private-window navigation attempt did not render before this capture ended; therefore this record does not claim a successful anonymous-browser test.

## Repository controls

- Repository API property has_discussions: true.
- Repository-level Sponsorships feature: enabled in the signed-in repository settings.
- The six configured categories recorded from GitHub's category manager are Announcements (maintainer-only), General, Ideas, Polls, Q&A (answers enabled), and Show and tell.
- The repository page visibly displays the Sponsor control.
- The work branch now contains .github/FUNDING.yml with the supported GitHub Sponsors mapping: github: bonaventuresimeon.
- IMPORTANT: main still contains the previous mailto: custom funding entry. GitHub reads repository funding links from the default branch. The corrected work-branch FUNDING.yml must be merged into main before the default-branch funding configuration is considered complete. Do not describe the repository Sponsor integration as fully merged/production-active until that happens.

## Skrill distinction

Skrill-to-Skrill transfers remain documented in SUPPORT.md using the registered recipient email. No verified public HTTPS Skrill payment URL was found, so no Skrill custom link has been added to FUNDING.yml. GitHub Sponsors and Skrill are separate payment channels.

## Captured screenshots and SHA-256

1. evidence/screenshots/20261211-github-sponsors-approval-dashboard.png
   SHA-256: 26b6111b7ac7a2427c0c938d1bbdd91ccaf790732c3577f3fa6d882d5f1da41e
   Size: 140,182 bytes
   Shows the approved-and-public message on the GitHub Sponsors dashboard.

2. evidence/screenshots/20261211-github-sponsors-profile-preview.png
   SHA-256: 96492c7035454318b4661c81e61a0e7ac5bcb76943e7b911b45a80e878c80914
   Size: 141,268 bytes
   Shows the GitHub Sponsors profile preview and public profile URL.

## Limitations

This evidence proves that GitHub displayed the profile as approved and public in the signed-in dashboard, and that the owner preview rendered at the public profile route. It does not prove a successful third-party sponsorship payment, a Skrill checkout link, or that the corrected repository FUNDING.yml has reached main.