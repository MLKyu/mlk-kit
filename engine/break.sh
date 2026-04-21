#!/usr/bin/env bash
# break.sh
# Manages the session-timer break anchor. Companion to modules/statusline/session-timer.sh.
#
# Usage:
#   break.sh            # same as 'reset'
#   break.sh reset      # overwrite anchor to now; timer will show 0 on next render
#   break.sh status     # print the current anchor state as JSON
#
# State: ${CLAUDE_PLUGIN_DATA}/timer-anchor.txt   (wall-clock epoch seconds)
set -euo pipefail

DATA_DIR="${CLAUDE_PLUGIN_DATA:-${HOME}/.claude/plugins/data/mlk-kit}"
mkdir -p "$DATA_DIR"
ANCHOR_FILE="${DATA_DIR}/timer-anchor.txt"

ACTION="${1:-reset}"

case "$ACTION" in
  reset)
    NOW=$(date +%s)
    echo "$NOW" > "$ANCHOR_FILE"
    jq -n --argjson now "$NOW" '{status: "reset", anchor_epoch: $now}'
    ;;
  status)
    if [ ! -f "$ANCHOR_FILE" ]; then
      jq -n '{status: "no-anchor"}'
      exit 0
    fi
    ANCHOR=$(cat "$ANCHOR_FILE" 2>/dev/null || echo "")
    if [ -z "$ANCHOR" ]; then
      jq -n '{status: "no-anchor"}'
      exit 0
    fi
    NOW=$(date +%s)
    ELAPSED=$((NOW - ANCHOR))
    MINUTES=$((ELAPSED / 60))
    jq -n \
      --argjson anchor "$ANCHOR" \
      --argjson elapsed "$ELAPSED" \
      --argjson minutes "$MINUTES" \
      '{status: "ok", anchor_epoch: $anchor, elapsed_seconds: $elapsed, elapsed_minutes: $minutes}'
    ;;
  *)
    echo "usage: break.sh [reset|status]" >&2
    exit 2
    ;;
esac
