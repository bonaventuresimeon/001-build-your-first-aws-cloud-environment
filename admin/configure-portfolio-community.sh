#!/usr/bin/env bash
# PURPOSE: enable GitHub Discussions across 300 numbered repositories and 30 application repositories,
# with an optional and separately guarded GitHub Sponsors funding link.
# WHY: the portfolio needs consistent technical discussion and contribution channels.
# INPUTS: GitHub owner name, authenticated gh CLI session, and explicit execution flags.
# DEFAULT: dry-run only. --execute is required to change repository settings or files.
# SIDE EFFECTS: enables Discussions and may add .github/FUNDING.yml to repositories.
# SAFETY: verifies the full 300 + 30 numbered inventory before making the first change;
# preserves existing funding files and processes repositories sequentially.
# LIMIT: --sponsors-profile-approved is an operator assertion, not automated eligibility
# verification. The Sponsors profile must actually be approved and live before using it.
set -Eeuo pipefail

OWNER="bonaventuresimeon"
EXECUTE="false"
CONFIGURE_FUNDING="false"
SPONSORS_PROFILE_APPROVED="false"

usage() {
  cat <<'USAGE'
Usage:
  bash admin/configure-portfolio-community.sh [options]

Options:
  --owner USERNAME                  GitHub account that owns the repositories
  --execute                         Apply changes (default is a read-only dry run)
  --configure-funding               Add .github/FUNDING.yml to each target repository
  --sponsors-profile-approved       Confirm the GitHub Sponsors profile is approved and live
  --help                            Show this help

The script targets exactly 300 repositories named NNN-topic and 30 repositories
named app-NN-topic. It enables GitHub Discussions on all 330 repositories.
Funding files are added only when BOTH funding flags are supplied.
USAGE
}

while (($#)); do
  case "$1" in
    --owner) OWNER="${2:?Missing value for --owner}"; shift 2 ;;
    --execute) EXECUTE="true"; shift ;;
    --configure-funding) CONFIGURE_FUNDING="true"; shift ;;
    --sponsors-profile-approved) SPONSORS_PROFILE_APPROVED="true"; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "ERROR: Unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ "$OWNER" =~ ^[A-Za-z0-9-]{1,39}$ ]] || { echo "ERROR: invalid GitHub owner." >&2; exit 2; }
# Funding files are blocked unless the operator explicitly confirms that the
# GitHub Sponsors profile is already approved and available.
if [[ "$CONFIGURE_FUNDING" == "true" && "$SPONSORS_PROFILE_APPROVED" != "true" ]]; then
  echo "ERROR: verify that the GitHub Sponsors profile is approved and live before adding funding links." >&2
  exit 2
fi

command -v gh >/dev/null 2>&1 || { echo "ERROR: GitHub CLI (gh) is required." >&2; exit 1; }
gh auth status --hostname github.com >/dev/null

# Retrieve repository names once, then build the numbered learning and application
# lists. No write occurs until the exact inventory is verified.
mapfile -t ALL_REPOS < <(gh repo list "$OWNER" --limit 1000 --json name --jq '.[].name')
LEARNING_REPOS=()
APPLICATION_REPOS=()

for name in "${ALL_REPOS[@]}"; do
  if [[ "$name" =~ ^[0-9]{3}-.+ ]]; then
    LEARNING_REPOS+=("$name")
  elif [[ "$name" =~ ^app-[0-9]{2}-.+ ]]; then
    APPLICATION_REPOS+=("$name")
  fi
done

if (("${#LEARNING_REPOS[@]}" != 300 || "${#APPLICATION_REPOS[@]}" != 30)); then
  echo "ERROR: expected exactly 300 learning repositories and 30 application repositories." >&2
  echo "Found: ${#LEARNING_REPOS[@]} learning, ${#APPLICATION_REPOS[@]} applications." >&2
  echo "No changes have been made." >&2
  exit 1
fi

declare -A SEEN_LEARNING=()
declare -A SEEN_APPLICATION=()
for name in "${LEARNING_REPOS[@]}"; do SEEN_LEARNING["${name%%-*}"]=1; done
for name in "${APPLICATION_REPOS[@]}"; do
  suffix="${name#app-}"
  SEEN_APPLICATION["${suffix%%-*}"]=1
done
for number in $(seq 1 300); do
  key="$(printf '%03d' "$number")"
  [[ -n "${SEEN_LEARNING[$key]:-}" ]] || { echo "ERROR: missing learning repository $key." >&2; exit 1; }
done
for number in $(seq 1 30); do
  key="$(printf '%02d' "$number")"
  [[ -n "${SEEN_APPLICATION[$key]:-}" ]] || { echo "ERROR: missing application repository $key." >&2; exit 1; }
done

TARGETS=("${LEARNING_REPOS[@]}" "${APPLICATION_REPOS[@]}")
printf 'Verified target set: %d learning repositories + %d application repositories = %d total.\n' \
  "${#LEARNING_REPOS[@]}" "${#APPLICATION_REPOS[@]}" "${#TARGETS[@]}"

# Safe default: report the intended work and exit before any GitHub write operation.
if [[ "$EXECUTE" != "true" ]]; then
  echo "DRY RUN ONLY. The following changes are planned:"
  echo "- Enable GitHub Discussions on all 330 repositories."
  if [[ "$CONFIGURE_FUNDING" == "true" ]]; then
    echo "- Add .github/FUNDING.yml linking to GitHub Sponsors on repositories without an existing funding file."
  else
    echo "- Funding files will not be changed."
  fi
  echo "Re-run with --execute to apply."
  exit 0
fi

DISCUSSIONS_ENABLED=0
DISCUSSIONS_ALREADY_ENABLED=0
FUNDING_CREATED=0
FUNDING_ALREADY_PRESENT=0
FAILED=0
REPO_INDEX=0

# Apply one repository at a time. Sequential calls make failures attributable
# and reduce API burst pressure across the account.
for name in "${TARGETS[@]}"; do
  ((REPO_INDEX+=1))
  full_name="$OWNER/$name"
  printf '\n[%d/330] %s\n' "$REPO_INDEX" "$full_name"

  current="$(gh api "repos/$full_name" --jq '.has_discussions' 2>/dev/null || printf 'unknown')"
  if [[ "$current" == "true" ]]; then
    echo "  Discussions already enabled."
    ((DISCUSSIONS_ALREADY_ENABLED+=1))
  else
    if gh repo edit "$full_name" --enable-discussions; then
      verified="$(gh api "repos/$full_name" --jq '.has_discussions' 2>/dev/null || printf 'false')"
      if [[ "$verified" == "true" ]]; then
        echo "  Discussions enabled and verified."
        ((DISCUSSIONS_ENABLED+=1))
      else
        echo "  ERROR: Discussions setting could not be verified."
        ((FAILED+=1))
      fi
    else
      echo "  ERROR: failed to enable Discussions."
      ((FAILED+=1))
    fi
  fi

  if [[ "$CONFIGURE_FUNDING" == "true" ]]; then
    funding_path="repos/$full_name/contents/.github/FUNDING.yml"
    if gh api "$funding_path" >/dev/null 2>&1; then
      echo "  Existing FUNDING.yml preserved."
      ((FUNDING_ALREADY_PRESENT+=1))
    else
      content="$(printf 'github: [%s]\n' "$OWNER" | base64 | tr -d '\n')"
      if gh api --method PUT "$funding_path" \
        -f message="Add GitHub Sponsors funding link" \
        -f content="$content" >/dev/null; then
        encoded_content="$(gh api "$funding_path" --jq '.content' 2>/dev/null || printf '')"
        decoded_content="$(printf '%s' "$encoded_content" | base64 --decode 2>/dev/null || printf '')"
        if grep -Fqx "github: [$OWNER]" <<< "$decoded_content"; then
          echo "  FUNDING.yml created and verified."
          ((FUNDING_CREATED+=1))
        else
          echo "  ERROR: FUNDING.yml was created but could not be verified."
          ((FAILED+=1))
        fi
      else
        echo "  ERROR: failed to create FUNDING.yml."
        ((FAILED+=1))
      fi
    fi
  fi
done

printf '\nCommunity configuration summary\n'
printf '  Discussions enabled: %d\n' "$DISCUSSIONS_ENABLED"
printf '  Discussions already enabled: %d\n' "$DISCUSSIONS_ALREADY_ENABLED"
printf '  Funding files created: %d\n' "$FUNDING_CREATED"
printf '  Funding files already present: %d\n' "$FUNDING_ALREADY_PRESENT"
printf '  Failures: %d\n' "$FAILED"

if ((FAILED > 0)); then
  echo "Some repositories need manual review."
  exit 1
fi

echo "PASS: all requested community configuration operations completed and verified."
