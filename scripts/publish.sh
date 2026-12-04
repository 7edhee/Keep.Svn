#!/usr/bin/env bash
# Publish this app to GitHub. Requires the GitHub CLI (`gh auth login` first).
#
#   ./scripts/publish.sh [OWNER] [REPO] [public|private]
set -euo pipefail

OWNER="${1:-}"
REPO="${2:-offline-personal-docs}"
VISIBILITY="${3:-public}"

cd "$(dirname "$0")/.."

if ! command -v gh >/dev/null 2>&1; then
  echo "GitHub CLI (gh) not found. Install it and run 'gh auth login'." >&2
  exit 1
fi

git init 2>/dev/null || true
git add .
git commit -m "Initial commit: Offline Docs app" 2>/dev/null || echo "Nothing new to commit"
git branch -M main

if [ -n "$OWNER" ]; then
  FULL="$OWNER/$REPO"
else
  FULL="$REPO"
fi

gh repo create "$FULL" "--$VISIBILITY" --source=. --remote=origin --push
echo "Pushed. Next: tag a release, e.g.  git tag v1.0.0 && git push origin v1.0.0"
