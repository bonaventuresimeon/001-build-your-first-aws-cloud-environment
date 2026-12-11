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

**Skrill recipient email:** `biwunor@gmail.com`.

Skrill's official support guidance confirms that a personal account can receive a Skrill-to-Skrill transfer using its registered email address or phone number. A sender starts the transfer from Skrill's Transfer area, selects Skrill-to-Skrill, enters the recipient email and amount, checks the summary, and confirms. See [receiving money through Skrill](https://www.skrill.com/en/support/question/89/how-do-i-receive-money-using-skrill/) and [sending Skrill-to-Skrill by email](https://www.skrill.com/en/support/question/104/how-can-i-send-money-to-e-mail-skrill-to-skrill/).

A public Skrill profile/payment URL has not yet been verified from the maintainer's active account. The email is a valid recipient identifier for a Skrill-to-Skrill transfer, but it is not a public HTTPS checkout link.

GitHub requires custom entries in `.github/FUNDING.yml` to be complete HTTP or HTTPS URLs. A `mailto:` value is not an acceptable custom funding URL. The invalid interim file has therefore been removed on the Project 001 work branch pending a verified Skrill URL. See [GitHub's Sponsor button requirements](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/displaying-a-sponsor-button-in-your-repository).

GitHub Sponsors is separate from Skrill. Nigeria is on the supported-region list, but a maintainer must complete the GitHub Sponsors profile, enable two-factor authentication, submit bank and tax information, and receive approval before advertising a GitHub Sponsors profile. See [Sponsors eligibility](https://docs.github.com/en/sponsors/getting-started-with-github-sponsors/about-github-sponsors) and [personal account setup](https://docs.github.com/en/sponsors/receiving-sponsorships-through-github-sponsors/setting-up-github-sponsors-for-your-personal-account).

## Rollout status

- [x] Skrill recipient email recorded in `SUPPORT.md` with the verified Skrill-to-Skrill transfer method.
- [x] Discussion category design and guidelines documented.
- [x] Discussion category forms prepared for General, Ideas, Q&A, and Show and Tell.
- [x] Invalid `mailto:` funding file removed from the Project 001 work branch.
- [ ] Restore `.github/FUNDING.yml` with a verified public Skrill HTTPS URL once the maintainer supplies or confirms it.
- [ ] Enable the repository Discussions feature in GitHub Settings.
- [ ] Create/verify the five category names and formats in the Discussions interface.
- [ ] Complete and receive approval for GitHub Sponsors before advertising a GitHub Sponsors profile.
