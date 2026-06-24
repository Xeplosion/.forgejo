#!/usr/bin/env bash
# =============================================================================
# template-sync.sh
# -----------------------------------------------------------------------------
# Implementer-side pull sync. Runs INSIDE a repo created from a template repo,
# and pulls the current shared files down from the .forgejo meta-repo so the
# implementer stays up to date after creation.
#
# The list of files to pull is DERIVED from the meta-repo's sync-config.yml at
# runtime (filtered to this repo's template branch). There is no per-repo file
# list to drift — sync-config.yml is the single source of truth.
#
# Reads .template-sync.yml for: source.repo, source.branch, pr.branch.
# Requires: yq (mikefarah), curl, FORGEJO_READ_TOKEN in the environment.
# On change: commits to pr.branch and sets synced=true for the workflow.
# =============================================================================
set -euo pipefail

CONFIG_FILE=".template-sync.yml"
FORGEJO_URL="https://git.xegames.online"

[[ -f "$CONFIG_FILE" ]] || { echo "No $CONFIG_FILE — nothing to sync."; exit 0; }

SOURCE_REPO=$(yq '.source.repo' "$CONFIG_FILE")
SOURCE_BRANCH=$(yq '.source.branch' "$CONFIG_FILE")          # this repo's template branch
SYNC_BRANCH=$(yq '.pr.branch // "template-sync/auto"' "$CONFIG_FILE")

# Authenticated GET against the meta-repo.
api() { curl -fsSL -H "Authorization: token ${FORGEJO_READ_TOKEN}" "$@"; }

# ---------------------------------------------------------------------------
# 1. Pull sync-config.yml from the meta-repo and select entries for our branch.
# ---------------------------------------------------------------------------
SYNC_CONFIG=$(api "${FORGEJO_URL}/api/v1/repos/${SOURCE_REPO}/raw/sync-config.yml?ref=main")
ENTRY_COUNT=$(echo "$SYNC_CONFIG" | yq '.shared | length')

TRACK=()   # entries are "SRC|DEST"
for ((i = 0; i < ENTRY_COUNT; i++)); do
  if echo "$SYNC_CONFIG" | yq ".shared[$i].branches[]" | grep -qx "$SOURCE_BRANCH"; then
    SRC=$(echo "$SYNC_CONFIG" | yq ".shared[$i].path")
    DEST=$(echo "$SYNC_CONFIG" | yq ".shared[$i].dest // \"$SRC\"")
    TRACK+=("$SRC|$DEST")
  fi
done

if [[ ${#TRACK[@]} -eq 0 ]]; then
  echo "No shared entries target $SOURCE_BRANCH — nothing to sync."
  exit 0
fi

git fetch origin
git checkout -B "$SYNC_BRANCH" origin/main
CHANGED=0

# Fetch one file from the meta-repo template branch and write it if it differs.
fetch_file() {
  local src="$1" dest="$2" content
  if ! content=$(api "${FORGEJO_URL}/api/v1/repos/${SOURCE_REPO}/raw/${src}?ref=${SOURCE_BRANCH}"); then
    echo "::warning::could not fetch ${src} from ${SOURCE_BRANCH}, skipping"
    return
  fi
  mkdir -p "$(dirname "$dest")"
  if [[ ! -f "$dest" ]] || ! diff -q <(printf '%s' "$content") "$dest" >/dev/null 2>&1; then
    printf '%s' "$content" > "$dest"
    git add "$dest"
    CHANGED=1
  fi
}

# ---------------------------------------------------------------------------
# 2. Pull each tracked path. Directory entries are expanded one level via the
#    contents API (sufficient for ISSUE_TEMPLATE/, which is flat).
# ---------------------------------------------------------------------------
for entry in "${TRACK[@]}"; do
  SRC="${entry%%|*}"
  DEST="${entry##*|}"

  if [[ "$SRC" == */ ]]; then
    SRC_DIR="${SRC%/}"; DEST_DIR="${DEST%/}"
    LISTING=$(api "${FORGEJO_URL}/api/v1/repos/${SOURCE_REPO}/contents/${SRC_DIR}?ref=${SOURCE_BRANCH}")
    while IFS= read -r child; do
      [[ -z "$child" ]] && continue
      rel="${child#"$SRC_DIR"/}"
      fetch_file "$child" "$DEST_DIR/$rel"
    done < <(echo "$LISTING" | yq -p json '.[] | select(.type == "file") | .path')
  else
    fetch_file "$SRC" "$DEST"
  fi
done

if [[ "$CHANGED" -eq 0 ]]; then
  echo "Nothing to sync."
  exit 0
fi

git commit -m "chore: sync shared template files from ${SOURCE_REPO}@${SOURCE_BRANCH}."
git push origin "$SYNC_BRANCH" --force-with-lease
echo "synced=true" >> "$GITHUB_OUTPUT"