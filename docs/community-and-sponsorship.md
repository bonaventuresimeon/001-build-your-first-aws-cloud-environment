# Project 001 community and sponsorship setup

This file records the repository's discussion design and funding routes.

## GitHub Discussions

**Enabled and verified on December 11, 2026.**

The repository Discussions feature is now enabled. GitHub's Discussions page shows these six built-in categories:

| Category | GitHub format/behavior | Project 001 use |
|---|---|---|
| 📣 Announcements | Announcement; restricted to maintainers | Release notes, roadmap updates, maintenance notices |
| #️⃣ General | Open-ended chat | AWS learning questions and general feedback |
| 💡 Ideas | Open-ended | Improvements to the first-environment guide and architecture |
| 📊 Polls | Poll | Community decisions about documentation and learning improvements |
| 🙏 Q&A | Q&A with answers enabled | Questions with a clear accepted answer |
| 🙌 Show and tell | Open-ended | Reproducible builds, test results, diagrams and learner outcomes |

The repository includes matching category-form files for `general`, `ideas`, `q-a`, and `show-and-tell`. Announcements is maintainer-only, and Polls uses GitHub's native Poll format. The category names and formats were inspected in GitHub's **Manage Discussion Categories** screen after enabling the feature. No welcome discussion or announcement has been published.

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

A public Skrill profile/payment URL has not been verified from the maintainer's active account. The email is a valid recipient identifier for a Skrill-to-Skrill transfer, but it is not a public HTTPS checkout link. It is not used as a GitHub funding destination.

The maintainer's GitHub Sponsors dashboard showed **Your GitHub Sponsors profile was approved and is now public** on December 11, 2026. Public profile: [github.com/sponsors/bonaventuresimeon](https://github.com/sponsors/bonaventuresimeon). The default-branch .github/FUNDING.yml now contains github: bonaventuresimeon, connecting the repository Sponsor button to the approved profile. See [GitHub's Sponsor button requirements](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/displaying-a-sponsor-button-in-your-repository).

GitHub Sponsors is separate from Skrill. The maintainer profile has been approved and is public. No account payout or tax details are published in this repository. See [Sponsors eligibility](https://docs.github.com/en/sponsors/getting-started-with-github-sponsors/about-github-sponsors) and [personal account setup](https://docs.github.com/en/sponsors/receiving-sponsorships-through-github-sponsors/setting-up-github-sponsors-for-your-personal-account).

## Rollout status

- [x] Repository Discussions feature enabled and verified through GitHub's repository setting.
- [x] Existing categories inspected: Announcements, General, Ideas, Polls, Q&A, and Show and tell.
- [x] Discussion forms prepared for General, Ideas, Q&A, and Show and tell.
- [x] Moderation and security guidance documented.
- [x] Skrill recipient email recorded in `SUPPORT.md` with the official Skrill-to-Skrill transfer method.
- [x] GitHub Sponsorships repository feature is enabled.
- [x] Invalid mailto custom URL replaced on main with the approved github: bonaventuresimeon Sponsors mapping.
- [x] Verify the GitHub Sponsors profile approval and public profile URL in Firefox.
- [x] Verify GitHub Sponsors profile approval in the signed-in dashboard; the approved username is listed in the default-branch funding file.
- [x] Commit the approved GitHub Sponsors mapping to the default branch; verified December 11, 2026.