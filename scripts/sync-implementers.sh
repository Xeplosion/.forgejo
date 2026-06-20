#!/usr/bin/env bash
set -euo pipefail

CONFIG_FILE=".template-sync.yml"
FORGEJO_URL="https://git.xegames.online"

if [[ ! -f "$CONFIG_FILE" ]]; then
  echo "No $CONFIG_FILE — nothing to sync."
  exit 0
fi

SOURCE_REPO=$(yq -r '.source.repo' "$CONFIG_FILE")
SOURCE_BRANCH=$(yq -r '.source.branch' "$CONFIG_FILE")
SYNC_BRANCH=$(yq -r '.pr.branch // "template-sync/auto"' "$CONFIG_FILE")
mapfile -t PATHS < <(yq -r '.paths[]' "$CONFIG_FILE")

git fetch origin
git checkout -B "$SYNC_BRANCH" origin/main

CHANGED=0
for p in "${PATHS[@]}"; do
  mkdir -p "$(dirname "$p")"
  if ! REMOTE=$(curl -fsSL \
        -H "Authorization: token ${FORGEJO_READ_TOKEN}" \
        "${FORGEJO_URL}/api/v1/repos/${SOURCE_REPO}/raw/${p}?ref=${SOURCE_BRANCH}"); then
    echo "::warning::could not fetch ${p}, skipping"
    continue
  fi
  if [[ ! -f "$p" ]] || ! diff -q <(printf '%s' "$REMOTE") "$p" >/dev/null 2>&1; then
    printf '%s' "$REMOTE" > "$p"
    git add "$p"
    CHANGED=1
  fi
done

if [[ "$CHANGED" -eq 0 ]]; then
  echo "Nothing to sync."
  exit 0
fi

git commit -m "chore: sync shared template files from ${SOURCE_REPO}@${SOURCE_BRANCH}."
git push origin "$SYNC_BRANCH" --force-with-lease
echo "synced=true" >> "$GITHUB_OUTPUT"