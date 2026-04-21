#!/usr/bin/env bash
# @module-id: focus-topic
# @name: Focus Topic
# @description: Today's focus line, set by the user at session start. Persists across turns.
# @deps: none
# @slot: flexible
# @default-priority: 50
#
# Reads from: ${CLAUDE_PLUGIN_DATA}/focus.txt (written by /style)
set -euo pipefail

DATA_DIR="${CLAUDE_PLUGIN_DATA:-${HOME}/.claude/plugins/data/mlk-kit}"
FOCUS_FILE="${DATA_DIR}/focus.txt"
[ -f "$FOCUS_FILE" ] || exit 0

TEXT=$(head -n 1 "$FOCUS_FILE" 2>/dev/null || true)
[ -z "$TEXT" ] && exit 0

printf '\033[96m🎯 %s\033[0m' "$TEXT"
