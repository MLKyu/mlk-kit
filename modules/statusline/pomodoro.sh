#!/usr/bin/env bash
# @module-id: pomodoro
# @name: Pomodoro
# @description: 25/5 work-break cycle countdown. 🍅 red during work, ☕ cyan during break. Auto-loops.
# @deps: none
# @slot: flexible
# @default-priority: 45
#
# Uses the shared timer anchor file (same one session-timer uses), so running
# /mlk-kit:break resets both the session timer and the pomodoro cycle. If no
# anchor exists yet, creates one at "now".
set -euo pipefail

PAYLOAD="${1:-/dev/stdin}"
[ -s "$PAYLOAD" ] || exit 0

WORK_MIN=25
BREAK_MIN=5
CYCLE_MIN=$((WORK_MIN + BREAK_MIN))

DATA_DIR="${CLAUDE_PLUGIN_DATA:-${HOME}/.claude/plugins/data/mlk-kit}"
mkdir -p "$DATA_DIR" 2>/dev/null || true
ANCHOR_FILE="${DATA_DIR}/timer-anchor.txt"

NOW=$(date +%s)
if [ ! -f "$ANCHOR_FILE" ]; then
  echo "$NOW" > "$ANCHOR_FILE"
fi

ANCHOR=$(cat "$ANCHOR_FILE" 2>/dev/null || echo "$NOW")
[ -z "$ANCHOR" ] && ANCHOR="$NOW"

ELAPSED_MIN=$(( (NOW - ANCHOR) / 60 ))
PHASE_MIN=$(( ELAPSED_MIN % CYCLE_MIN ))

RESET='\033[0m'
if [ "$PHASE_MIN" -lt "$WORK_MIN" ]; then
  REMAINING=$(( WORK_MIN - PHASE_MIN ))
  printf '\033[91m🍅 %dm%b' "$REMAINING" "$RESET"
else
  REMAINING=$(( CYCLE_MIN - PHASE_MIN ))
  printf '\033[96m☕ %dm%b' "$REMAINING" "$RESET"
fi
