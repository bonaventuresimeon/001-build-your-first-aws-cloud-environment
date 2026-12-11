# Project 001 community and sponsorship setup

This file records the repository's discussion design and funding routes.

## GitHub Discussions

**Enabled and verified on December 11, 2026.** The GitHub repository API reports has_discussions: true, and the signed-in GitHub Discussions category manager showed these six categories. The General, Ideas, Q&A, and Show and tell categories have corresponding form templates in .github/DISCUSSION_TEMPLATE. No welcome discussion or announcement has been published.

Configured GitHub categories:

| Category | Format | Purpose |
|---|---|---|
| 📣 Announcements | Announcement | Maintainer-only project updates, milestones, release notes, and maintenance notices |
| #️⃣ General | Open-ended | AWS learning questions, general conversation, and project feedback |
| 💡 Ideas | Open-ended | Improvements to the first-environment guide, architecture, security controls, and learning flow |
| 📊 Polls | Poll | Community votes on documentation, labs, and learning improvements |
| 🙏 Q&A | Question and Answer | Questions that benefit from a clear accepted answer; answers are enabled |
| 🙌 Show and tell | Open-ended | Reproducible environment builds, test results, diagrams, and learner outcomes |

The category names/slugs used by the form files are `general`, `ideas`, `q-a`, and `show-and-tell`. The Announcements category is intended for maintainers to post directly, so no submission form is needed.

## Discussion standards

- Keep discussion focused on building, securing, understanding, verifying, and cleaning up the first AWS environment.
- Include AWS Region and relevant service names when useful, but never post account IDs, credentials, MFA codes, private keys, access tokens, or unredacted console output.
- For a technical question, include the exact command, expected behavior, observed behavior, redacted error output, and what has already been checked.
- For proposed changes, explain the problem, the suggested change, benefits, security implications, and potential cost impact.
- For a build report, distinguish source-only tests from AWS-validated and actually deployed results.
- Report security vulnerabilities privately using the repository's SECURITY.md instructions rather than opening a public discussion.

GitHub lets maintainers manage category formats and descriptions in the Discussions interface. The category forms stored in `.github/DISCUSSION_TEMPLATE/` must match the category slugs. See [managing discussion categories](https://docs.github.com/en/discussions/managing-discussions-for-your-community/managing-categories-for-discussions) and [creating discussion category forms](https://docs.github.com/en/discussions/managing-discussions-for-your-community/creating-discussion-category-forms).

## Sponsorship configuration

The maintainer's GitHub Sponsors dashboard showed the approval message **Your GitHub Sponsors profile was approved and is now public** on December 11, 2026. The public profile is [github.com/sponsors/bonaventuresimeon](https://github.com/sponsors/bonaventuresimeon). The default-branch .github/FUNDING.yml now contains github: bonaventuresimeon, which connects the repository Sponsor button to the approved profile. GitHub Sponsors is separate from Skrill.

The Skrill recipient email, biwunor@gmail.com, remains a manual Skrill-to-Skrill transfer identifier. No public Skrill HTTPS checkout/profile URL has been verified, so no Skrill custom link is included in .github/FUNDING.yml. See [displaying a sponsor button](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/displaying-a-sponsor-button-in-your-repository) and [Sponsors eligibility](https://docs.github.com/en/sponsors/getting-started-with-github-sponsors/about-github-sponsors).

## Rollout status

- [x] Skrill contact email recorded with clear interim-link behavior.
- [x] Default-branch GitHub FUNDING.yml points to the approved GitHub Sponsors profile.
- [x] Discussion category design and guidelines documented.
- [x] Discussion category forms prepared for General, Ideas, Q&A, and Show and tell.
- [x] Enable and verify the repository Discussions feature.
- [x] Verify all six built-in GitHub Discussion categories and the Q&A answer setting.
- [x] Set the approved GitHub Sponsors username in the default-branch .github/FUNDING.yml.
- [ ] Add the verified public Skrill URL when supplied.
- [x] Verify the approved and public GitHub Sponsors profile in Firefox.
