# Project 001 community and sponsorship setup

This file records the repository's discussion design and funding routes.

## GitHub Discussions

**Verified repository setting at preparation time:** Discussions is disabled (`has_discussions: false`). The connected GitHub repository tool can read this setting and commit repository files, but does not expose the repository-settings write operation needed to enable the feature. The setting must be switched on in GitHub before category forms below become active.

To enable it:

1. Open the repository's [Settings](https://github.com/bonaventuresimeon/001-build-your-first-aws-cloud-environment/settings).
2. Open **General** and find **Features**.
3. Enable **Discussions** and save the setting.
4. Open the new **Discussions** tab and review the starter categories.
5. Keep the recommended categories below, or create them with the exact category slugs so the form templates match.

Recommended categories:

| Category | Format | Purpose |
|---|---|---|
| 📣 Announcements | Announcement | Maintainer-only project updates, milestones, release notes, and maintenance notices |
| #️⃣ General | Open-ended | AWS learning questions, general conversation, and project feedback |
| 💡 Ideas | Open-ended | Improvements to the first-environment guide, architecture, security controls, and learning flow |
| 🙏 Q&A | Question and Answer | Questions that benefit from a clear accepted answer |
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

The repository's `.github/FUNDING.yml` contains an interim custom contact link:

- Recipient/contact email: `biwunor@gmail.com`
- Link behavior: opens an email composer to coordinate a Skrill contribution.
- Direct Skrill payment URL: pending receipt and verification from the maintainer.

The mail link is not a Skrill checkout URL and no payment is taken by clicking it. The public Skrill URL should replace or supplement the email contact only after the maintainer supplies it.

GitHub's funding file supports custom funding URLs and GitHub Sponsors usernames. The current file does not assert that a GitHub Sponsors profile is approved. The maintainer must complete the GitHub Sponsors application and profile setup separately before a GitHub Sponsors username is advertised. Nigeria appears on GitHub's supported-region list, but payout eligibility and profile approval still depend on GitHub's requirements, identity, tax, payout, and two-factor authentication checks. See [displaying a sponsor button](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/displaying-a-sponsor-button-in-your-repository), [Sponsors eligibility](https://docs.github.com/en/sponsors/getting-started-with-github-sponsors/about-github-sponsors), and [personal account setup](https://docs.github.com/en/sponsors/receiving-sponsorships-through-github-sponsors/setting-up-github-sponsors-for-your-personal-account).

## Rollout status

- [x] Skrill contact email recorded with clear interim-link behavior.
- [x] GitHub FUNDING.yml prepared with a mailto contact, not an invented payment URL.
- [x] Discussion category design and guidelines documented.
- [x] Discussion category forms prepared for General, Ideas, Q&A, and Show and tell.
- [ ] Enable the repository Discussions feature in GitHub Settings.
- [ ] Create/verify the five category names and formats in the Discussions UI.
- [ ] Merge this community branch into the default branch after review and the billing/CI pause is resolved.
- [ ] Add the verified public Skrill URL when supplied.
- [ ] Complete and receive approval for GitHub Sponsors before advertising a GitHub Sponsors profile.
