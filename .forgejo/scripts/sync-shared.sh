#!/usr/bin/env bash
# =============================================================================
# .forgejo/scripts/sync-shared.sh
# -----------------------------------------------------------------------------
# Core shared-file sync logic, shared by the push-triggered and manual
# workflows so the loop exists in ONE place. Reads sync-config.yml (the single
# source of truth for what-syncs-where) and copies each shared file onto the
# template branches that list it, committing + pushing only real changes.
#
# Usage:  sync-shared.sh <changed|all>
#   changed : only sync entries touched by HEAD~1..HEAD (push trigger)
#   all     : sync every entry (manual / full)
#
# Env:
#   TARGET_BRANCH   one template branch, or "all" (default: all)
#   SYNC_TOKEN      Forgejo token with push access (required)
#
# Assumes: yq (mikefarah) on PATH, and git identity + signing already configured
# by the calling workflow (commits made here inherit that signing config).
# =============================================================================
set -uo pipefail    # intentionally not -e: we track failures and keep going

MODE="${1:?usage: sync-shared.sh <changed|all>}"
TARGET_BRANCH="${TARGET_BRANCH:-all}"
CONFIG="sync-config.yml"
REMOTE_URL="https://x-token:${SYNC_TOKEN}@git.xegames.online/XeplosionGames/.forgejo.git"

CHANGED=""
[ "$MODE" = "changed" ] && CHANGED=$(git diff --name-only HEAD~1 HEAD)

# In "all" mode every entry qualifies; in "changed" mode an entry qualifies only
# if one of the changed files matches its source path (file = exact, dir = prefix).
entry_qualifies() {
  local src="$1" f
  [ "$MODE" = "all" ] && return 0
  while IFS= read -r f; do
    if [[ "$src" == */ ]]; then
      [[ "$f" == "${src}"* ]] && return 0
    else
      [[ "$f" == "$src" ]] && return 0
    fi
  done <<< "$CHANGED"
  return 1
}

ENTRY_COUNT=$(yq '.shared | length' "$CONFIG")
FAILED=false
SUMMARY=""

for ((i = 0; i < ENTRY_COUNT; i++)); do
  SRC=$(yq ".shared[$i].path" "$CONFIG")
  DEST=$(yq ".shared[$i].dest // \"$SRC\"" "$CONFIG")
  BRANCHES=$(yq ".shared[$i].branches[]" "$CONFIG")

  entry_qualifies "$SRC" || continue
  SRC_CLEAN="${SRC%/}"
  DEST_CLEAN="${DEST%/}"
  echo "::group::$SRC"

  while IFS= read -r branch; do
    [ -z "$branch" ] && continue
    # Honor a single-branch target when the caller asked for one.
    if [ "$TARGET_BRANCH" != "all" ] && [ "$branch" != "$TARGET_BRANCH" ]; then
      continue
    fi

    # Start each branch from its current remote state.
    git clean -fd
    git fetch origin "$branch" 2>/dev/null || true
    if git show-ref --verify --quiet "refs/remotes/origin/$branch"; then
      git checkout -B "$branch" "origin/$branch"
    else
      git checkout -b "$branch"
    fi

    # Copy the file, or every file under the directory, from main → dest.
    if [[ "$SRC" == */ ]]; then
      while IFS= read -r entry; do
        rel="${entry#"$SRC_CLEAN"/}"
        out="$DEST_CLEAN/$rel"
        mkdir -p "$(dirname "$out")"
        git show "main:$entry" > "$out"
        git add "$out"
      done < <(git ls-tree -r --name-only main "$SRC_CLEAN")
    else
      mkdir -p "$(dirname "$DEST_CLEAN")"
      git show "main:$SRC_CLEAN" > "$DEST_CLEAN"
      git add "$DEST_CLEAN"
    fi

    # Only commit + push if the branch actually differs.
    if git diff --staged --quiet; then
      SUMMARY="$SUMMARY\n  - $SRC → $branch (no change)"
    else
      git commit -m "chore: sync $SRC_CLEAN from main."
      if git push "$REMOTE_URL" "$branch"; then
        SUMMARY="$SUMMARY\n  - $SRC → $branch ✅"
      else
        echo "::error::failed to push $SRC to $branch"
        FAILED=true
        SUMMARY="$SUMMARY\n  - $SRC → $branch ❌ FAILED"
      fi
    fi

    git checkout main
  done <<< "$BRANCHES"
  echo "::endgroup::"
done

echo "======== Sync summary (mode: $MODE, target: $TARGET_BRANCH) ========"
echo -e "${SUMMARY:-  (nothing matched)}"
echo "===================================================================="
[ "$FAILED" = false ] || { echo "One or more syncs failed."; exit 1; }