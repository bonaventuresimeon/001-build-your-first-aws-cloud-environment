# Portfolio-wide GitHub community configuration

This administrative utility is separate from the AWS lab. It configures the 300 numbered learning repositories and 30 application repositories owned by the portfolio account.

## Linux prerequisites

Install GitHub CLI on Ubuntu using the official installation guide:
https://github.com/cli/cli/blob/trunk/docs/install_linux.md

Authenticate:

```bash
gh auth login
gh auth status
```

The authenticated account must have administrator permission on every target repository.

## 1. Review the dry run

From a clone of this repository:

```bash
bash admin/configure-portfolio-community.sh --owner bonaventuresimeon
```

The script checks that it can find exactly 300 numbered learning repositories and 30 `app-NN-` application repositories. It makes no changes unless `--execute` is supplied.

## 2. Enable GitHub Discussions

```bash
bash admin/configure-portfolio-community.sh \
  --owner bonaventuresimeon \
  --execute
```

The script enables Discussions only where they are not already enabled and verifies the resulting repository setting. GitHub CLI supports `gh repo edit --enable-discussions`; see the official [gh repo edit reference](https://cli.github.com/manual/gh_repo_edit).

After enabling, review the default categories and adjust them to suit each project's audience. Useful categories include Announcements, General, Q&A, Ideas, and Show and Tell. GitHub supports open-ended, Q&A, and announcement category formats; see [Managing categories for discussions](https://docs.github.com/en/discussions/managing-discussions-for-your-community/managing-categories-for-discussions).

## 3. Add GitHub Sponsors funding links

GitHub Sponsors must first be approved and the sponsored developer profile must be live. This script cannot apply for approval, submit bank/tax details, or create sponsorship tiers.

After the profile is approved, run:

```bash
bash admin/configure-portfolio-community.sh \
  --owner bonaventuresimeon \
  --execute \
  --configure-funding \
  --sponsors-profile-approved
```

This adds `.github/FUNDING.yml` with the GitHub Sponsors username to repositories that do not already have a funding file. Existing funding files are preserved.

GitHub documents `.github/FUNDING.yml` as the repository sponsor-button configuration. See [Displaying a sponsor button in your repository](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/displaying-a-sponsor-button-in-your-repository).

## Safety and operational notes

- Dry-run is the default; `--execute` is mandatory for changes.
- The script refuses to proceed unless it finds exactly 300 learning repositories and 30 application repositories.
- Repository changes are performed sequentially to reduce API burst pressure.
- Existing `FUNDING.yml` files are not overwritten.
- The funding operation requires the explicit `--sponsors-profile-approved` acknowledgement.
- Review the final summary and investigate every reported failure.
