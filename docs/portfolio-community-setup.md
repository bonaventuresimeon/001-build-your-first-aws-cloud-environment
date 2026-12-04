# Portfolio-wide GitHub community configuration

This administrative utility is separate from the AWS network release. It supports the 300 numbered Cloud Engineering, DevOps, and Cybersecurity repositories and the 30 application repositories.

## What the utility does

The script at admin/configure-portfolio-community.sh can:

- Check that the owner has exactly 300 numbered repositories and 30 app-NN repositories, with no missing sequence numbers.
- Enable GitHub Discussions where the feature is not already enabled.
- Read the repository setting again to verify that Discussions is enabled.
- Optionally add .github/FUNDING.yml when the GitHub Sponsors profile is approved and the operator explicitly requests funding configuration.
- Preserve existing FUNDING.yml files.

It does not create discussion categories, apply for GitHub Sponsors, configure payment details, or establish sponsorship tiers. Discussion categories still require review and configuration by an administrator. The Sponsors profile must be approved and live before adding funding links.

## Linux prerequisites

Install GitHub CLI on Ubuntu using the [official Linux installation guide](https://github.com/cli/cli/blob/trunk/docs/install_linux.md).

Authenticate and inspect the active session:

```bash
gh auth login
gh auth status
```

The authenticated account must have administrator permission on every target repository. Do not paste the GitHub access token into chat, source files, screenshots, or shell history.

## Review the dry run

From a clone of this repository:

```bash
bash admin/configure-portfolio-community.sh --owner bonaventuresimeon
```

The script defaults to read-only mode. It lists the target repositories, verifies the complete 300 + 30 sequence, and prints which settings it intends to change. It exits without modifying repositories if the counts or sequence numbers are incomplete.

## Enable GitHub Discussions

Only after reviewing the exact target inventory, run:

```bash
bash admin/configure-portfolio-community.sh \
  --owner bonaventuresimeon \
  --execute
```

The script uses GitHub CLI's gh repo edit --enable-discussions command and then reads has_discussions again through the GitHub API to verify the setting. See the [gh repo edit reference](https://cli.github.com/manual/gh_repo_edit).

After Discussions are enabled, a repository administrator should create or review categories suitable for the audience. Typical categories include Announcements, General, Q&A, Ideas, and Show and Tell. See [Managing categories for discussions](https://docs.github.com/en/discussions/managing-discussions-for-your-community/managing-categories-for-discussions).

## Configure GitHub Sponsors funding links

GitHub Sponsors must first approve the account and make the sponsor profile live. This script cannot apply for approval, submit payment or tax details, or create sponsorship tiers.

Only after approval has been independently verified, run:

```bash
bash admin/configure-portfolio-community.sh \
  --owner bonaventuresimeon \
  --execute \
  --configure-funding \
  --sponsors-profile-approved
```

This adds .github/FUNDING.yml containing the GitHub Sponsors username to repositories that do not already have a funding file. Existing files are preserved. The --sponsors-profile-approved flag is a human assertion; it is not an automated check of the account's eligibility.

GitHub documents the funding file in [Displaying a sponsor button in your repository](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/displaying-a-sponsor-button-in-your-repository).

## Operational safety

- The default is read-only; --execute is required for changes.
- The script refuses to proceed unless all 300 learning repositories and 30 application repositories are present.
- The sequence check confirms every expected number exists.
- Repository changes are performed sequentially to reduce API burst pressure.
- Existing funding files are never overwritten.
- Funding configuration is blocked unless both funding flags are supplied.
- The final summary reports enabled, already-enabled, created, existing and failed counts.
- Review and investigate every failure before claiming the portfolio is fully configured.

**Current status:** the script has not been run against the 330 repositories. Discussions settings, category configuration, and Sponsors links remain unverified.
