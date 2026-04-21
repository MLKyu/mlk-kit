#!/usr/bin/env bash
# @module-id: git-status
# @name: Git Status
# @description: Shows uncommitted changes counter (±N ?M).
# @deps: git, jq
# @slot: flexible
# @default-priority: 30
set -euo pipefail

PAYLOAD="${1:-/dev/stdin}"
CWD=$(jq -r '.workspace.current_dir // .cwd // "."' "$PAYLOAD" 2>/dev/null || echo ".")

cd "$CWD" 2>/dev/null || exit 0
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0

PORCELAIN=$(git status --porcelain 2>/dev/null || true)
MODIFIED=$(printf '%s\n' "$PORCELAIN" | grep -cE '^.M|^M.' || true)
UNTRACKED=$(printf '%s\n' "$PORCELAIN" | grep -c '^??' || true)
BRANCH=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo '-')

RESET='\033[0m'
if [ "$MODIFIED" -eq 0 ] && [ "$UNTRACKED" -eq 0 ]; then
  printf '\033[92m🌿 %s ✓%b' "$BRANCH" "$RESET"
else
  printf '\033[93m🌿 %s ±%d ?%d%b' "$BRANCH" "$MODIFIED" "$UNTRACKED" "$RESET"
fi
