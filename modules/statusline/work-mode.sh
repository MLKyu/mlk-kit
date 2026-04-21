#!/usr/bin/env bash
# @module-id: work-mode
# @name: Work Mode
# @description: Detects current activity from the transcript (heuristic): 🔨 code, 🐛 debug, 📝 review, 🔍 explore.
# @deps: jq, grep
# @slot: flexible
# @default-priority: 60
set -euo pipefail

RESET='\033[0m'
CODE_COLOR='\033[93m'     # yellow
DEBUG_COLOR='\033[91m'    # red
REVIEW_COLOR='\033[96m'   # cyan
EXPLORE_COLOR='\033[95m'  # magenta

PAYLOAD="${1:-/dev/stdin}"
TRANSCRIPT=$(jq -r '.transcript_path // empty' "$PAYLOAD" 2>/dev/null || true)
[ -z "$TRANSCRIPT" ] && { printf '%b🔨 code%b' "$CODE_COLOR" "$RESET"; exit 0; }
[ -f "$TRANSCRIPT" ] || { printf '%b🔨 code%b' "$CODE_COLOR" "$RESET"; exit 0; }

TAIL=$(tail -n 60 "$TRANSCRIPT" 2>/dev/null || true)

if printf '%s' "$TAIL" | grep -qiE 'error|exception|stack trace|null|crash|bug'; then
  printf '%b🐛 debug%b' "$DEBUG_COLOR" "$RESET"
elif printf '%s' "$TAIL" | grep -qiE 'review|feedback|critique|critical'; then
  printf '%b📝 review%b' "$REVIEW_COLOR" "$RESET"
elif printf '%s' "$TAIL" | grep -qiE 'find|search|explore|where|locate'; then
  printf '%b🔍 explore%b' "$EXPLORE_COLOR" "$RESET"
else
  printf '%b🔨 code%b' "$CODE_COLOR" "$RESET"
fi
