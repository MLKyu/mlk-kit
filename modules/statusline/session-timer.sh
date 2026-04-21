#!/usr/bin/env bash
# @module-id: session-timer
# @name: Session Timer
# @description: Time since session start or last break. Suggests a break after 90 minutes. Reset via /mlk-kit:break.
# @deps: jq
# @slot: flexible
# @default-priority: 40
#
# State files in ${CLAUDE_PLUGIN_DATA}:
#   timer-session.txt   last seen session_id (for change detection)
#   timer-anchor.txt    wall-clock epoch of the zero point (session start OR last break)
#
# If the session_id in the payload differs from the cached one, the anchor resets to now.
# The companion `engine/break.sh reset` also writes the anchor to now.
set -euo pipefail

PAYLOAD="${1:-/dev/stdin}"
[ -s "$PAYLOAD" ] || exit 0

DATA_DIR="${CLAUDE_PLUGIN_DATA:-${HOME}/.claude/plugins/data/mlk-kit}"
mkdir -p "$DATA_DIR" 2>/dev/null || true
SESSION_FILE="${DATA_DIR}/timer-session.txt"
ANCHOR_FILE="${DATA_DIR}/timer-anchor.txt"

NOW=$(date +%s)
CURRENT_SESSION=$(jq -r '.session_id // ""' "$PAYLOAD" 2>/dev/null || echo "")
CACHED_SESSION=""
[ -f "$SESSION_FILE" ] && CACHED_SESSION=$(cat "$SESSION_FILE" 2>/dev/null || echo "")

if [ -z "$CURRENT_SESSION" ]; then
  # No session info — fall back to cost.total_duration_ms (keeps legacy behavior).
  DURATION_MS=$(jq -r '.cost.total_duration_ms // 0' "$PAYLOAD" 2>/dev/null || echo "0")
  MINUTES=$(( DURATION_MS / 60000 ))
else
  if [ "$CURRENT_SESSION" != "$CACHED_SESSION" ] || [ ! -f "$ANCHOR_FILE" ]; then
    # New (or unknown) session — reset anchor.
    echo "$CURRENT_SESSION" > "$SESSION_FILE"
    echo "$NOW" > "$ANCHOR_FILE"
  fi
  ANCHOR=$(cat "$ANCHOR_FILE" 2>/dev/null || echo "$NOW")
  [ -z "$ANCHOR" ] && ANCHOR="$NOW"
  MINUTES=$(( (NOW - ANCHOR) / 60 ))
fi

RESET='\033[0m'
if [ "$MINUTES" -ge 90 ]; then
  printf '\033[91m☕ %dm (break?)%b' "$MINUTES" "$RESET"
elif [ "$MINUTES" -ge 60 ]; then
  printf '\033[93m⏱ %dm%b' "$MINUTES" "$RESET"
elif [ "$MINUTES" -ge 1 ]; then
  printf '\033[92m⏱ %dm%b' "$MINUTES" "$RESET"
else
  printf '\033[90m⏱ <1m%b' "$RESET"
fi
