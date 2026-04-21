#!/usr/bin/env bash
# @module-id: mini-pet
# @name: Mini Pet
# @description: Your assigned mascot's face, live in the statusline. Reacts to session state.
# @deps: jq
# @slot: flexible
# @default-priority: 5
#
# Reads the assigned mascot from ${CLAUDE_PLUGIN_DATA}/mascot.json and picks a
# short face kaomoji based on current session state. Falls back to a generic (^_^)
# if no mascot is assigned yet.
set -euo pipefail

PAYLOAD="${1:-/dev/stdin}"
[ -s "$PAYLOAD" ] || exit 0

DATA_DIR="${CLAUDE_PLUGIN_DATA:-${HOME}/.claude/plugins/data/mlk-kit}"
MASCOT_FILE="${DATA_DIR}/mascot.json"

MASCOT_ID="mew"
if [ -f "$MASCOT_FILE" ]; then
  MASCOT_ID=$(jq -r '.id // "mew"' "$MASCOT_FILE" 2>/dev/null || echo "mew")
fi

# Derive mood from session state
EXCEEDS=$(jq -r '.exceeds_200k_tokens // false' "$PAYLOAD" 2>/dev/null || echo "false")

# Use shared timer anchor to judge elapsed time (same source session-timer uses)
ANCHOR_FILE="${DATA_DIR}/timer-anchor.txt"
NOW=$(date +%s)
if [ -f "$ANCHOR_FILE" ]; then
  ANCHOR=$(cat "$ANCHOR_FILE" 2>/dev/null || echo "$NOW")
  [ -z "$ANCHOR" ] && ANCHOR="$NOW"
  MINUTES=$(( (NOW - ANCHOR) / 60 ))
else
  DURATION_MS=$(jq -r '.cost.total_duration_ms // 0' "$PAYLOAD" 2>/dev/null || echo "0")
  MINUTES=$(( DURATION_MS / 60000 ))
fi

if   [ "$EXCEEDS" = "true" ];   then MOOD="stressed"
elif [ "$MINUTES" -ge 90 ];     then MOOD="tired"
else                                 MOOD="working"
fi

# Face lookup: mascot_id + mood -> kaomoji face (no body, fits in statusline)
FACE=""
case "${MASCOT_ID}_${MOOD}" in
  mew_working)    FACE="(ᐛ )"  ;;
  mew_tired)      FACE="(-.-)"  ;;
  mew_stressed)   FACE="(@_@)"  ;;
  mochi_working)  FACE="(·.·)"  ;;
  mochi_tired)    FACE="(-.-)"  ;;
  mochi_stressed) FACE="(O.O)"  ;;
  kuma_working)   FACE="(·ᴥ·)"  ;;
  kuma_tired)     FACE="(-ᴥ-)"  ;;
  kuma_stressed)  FACE="(⊙ᴥ⊙)" ;;
  bolt_working)   FACE="[·_·]"  ;;
  bolt_tired)     FACE="[-_-]"  ;;
  bolt_stressed)  FACE="[!_!]"  ;;
  pip_working)    FACE="(·.·)"  ;;
  pip_tired)      FACE="(-.-)"  ;;
  pip_stressed)   FACE="(O.O)"  ;;
  wisp_working)   FACE="(· ·)"  ;;
  wisp_tired)     FACE="(- -)"  ;;
  wisp_stressed)  FACE="(⊙ ⊙)" ;;
  *)              FACE="(^_^)"  ;;
esac

# Color by mood
case "$MOOD" in
  stressed) COLOR='\033[91m' ;;
  tired)    COLOR='\033[93m' ;;
  working)  COLOR='\033[96m' ;;
  *)        COLOR='\033[0m'  ;;
esac
RESET='\033[0m'

printf '%b%s%b' "$COLOR" "$FACE" "$RESET"
