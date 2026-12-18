#!/bin/zsh

set -euo pipefail

export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"
export GIT_TERMINAL_PROMPT=0
export GIT_SSH_COMMAND="${GIT_SSH_COMMAND:-ssh -o BatchMode=yes}"

REPO_DIR="${0:A:h:h}"
CACHE_FILE="docs/criterion-cache.json"
REPORT_FILE="docs/criterion-movies.html"
BUNDLED_CACHE_FILE="firefox-extension/data/criterion-cache.json"
LOG_PREFIX="[criterion-imdb-publish]"

cache_timestamp() {
  node -e '
    const fs = require("node:fs");
    const { generatedAt, entries, count } = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
    if (typeof generatedAt !== "string" || !Array.isArray(entries) || entries.length === 0 || entries.length !== count) {
      throw new Error("Invalid Criterion cache: " + process.argv[1]);
    }
    console.log(new Date(generatedAt).toISOString());
  ' "$1"
}

if [[ ! -s "$REPO_DIR/$REPORT_FILE" ]]; then
  echo "$LOG_PREFIX missing or empty report: $REPO_DIR/$REPORT_FILE" >&2
  exit 1
fi
git -C "$REPO_DIR" fetch --no-tags origin refs/heads/main:refs/remotes/origin/main
PUBLISH_BASE="$(git -C "$REPO_DIR" rev-parse refs/remotes/origin/main)"
PUBLISH_DIR="$(mktemp -d "${TMPDIR:-/tmp}/criterion-publish.XXXXXXXX")"
PUBLISH_TREE="$PUBLISH_DIR/worktree"

cleanup() {
  if [[ -d "$PUBLISH_TREE" ]]; then
    git -C "$REPO_DIR" worktree remove --force "$PUBLISH_TREE"
  fi
  rmdir "$PUBLISH_DIR"
}
trap cleanup EXIT

git -C "$REPO_DIR" worktree add --quiet --detach "$PUBLISH_TREE" "$PUBLISH_BASE"
PUBLISHED_AT="$(cache_timestamp "$PUBLISH_TREE/$CACHE_FILE")"
cp "$REPO_DIR/$CACHE_FILE" "$PUBLISH_TREE/$CACHE_FILE"
REFRESHED_AT="$(cache_timestamp "$PUBLISH_TREE/$CACHE_FILE")"

if [[ "$REFRESHED_AT" < "$PUBLISHED_AT" ]]; then
  echo "$LOG_PREFIX refusing to replace $PUBLISHED_AT with older refresh $REFRESHED_AT" >&2
  exit 1
fi

cp "$REPO_DIR/$REPORT_FILE" "$PUBLISH_TREE/$REPORT_FILE"
cp "$PUBLISH_TREE/$CACHE_FILE" "$PUBLISH_TREE/$BUNDLED_CACHE_FILE"
git -C "$PUBLISH_TREE" add -- "$CACHE_FILE" "$REPORT_FILE" "$BUNDLED_CACHE_FILE"

if git -C "$PUBLISH_TREE" diff --cached --quiet; then
  echo "$LOG_PREFIX refresh $REFRESHED_AT already on GitHub"
  exit 0
fi

git -C "$PUBLISH_TREE" commit -m "Publish Criterion refresh for ${REFRESHED_AT%%T*}"
git -C "$PUBLISH_TREE" push origin HEAD:refs/heads/main
echo "$LOG_PREFIX pushed refresh $REFRESHED_AT to GitHub"
