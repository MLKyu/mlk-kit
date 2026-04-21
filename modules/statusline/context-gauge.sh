#!/usr/bin/env bash
# @module-id: context-gauge
# @name: Context Gauge
# @description: 8-bar color gauge driven by session cost. Green→yellow→orange→red as it fills.
# @deps: jq, awk
# @slot: flexible
# @default-priority: 10
#
# NOTE: Claude Code's statusline payload does not expose the current context-token
# count, so this gauge uses accumulated session cost (cost.total_cost_usd) as a
# visible proxy. When the binary `exceeds_200k_tokens` flag flips true, we switch
# to a red full bar to signal the real limit has been hit.
set -euo pipefail

PAYLOAD="${1:-/dev/stdin}"
[ -s "$PAYLOAD" ] || exit 0

EXCEEDS=$(jq -r '.exceeds_200k_tokens // false' "$PAYLOAD" 2>/dev/null || echo "false")

if [ "$EXCEEDS" = "true" ]; then
  printf '\033[91m▓▓▓▓▓▓▓▓!!\033[0m'
  exit 0
fi

COST=$(jq -r '.cost.total_cost_usd // 0' "$PAYLOAD" 2>/dev/null || echo "0")

BARS=$(awk -v c="$COST" 'BEGIN {
  if      (c >= 100) print 8
  else if (c >=  30) print 7
  else if (c >=  10) print 6
  else if (c >=   3) print 5
  else if (c >=   1) print 4
  else if (c >= 0.3) print 3
  else if (c >= 0.1) print 2
  else if (c >    0) print 1
  else               print 0
}')

# Color by level:
#   0-3 bars → green (healthy)
#   4-5 bars → yellow (moderate)
#   6-7 bars → orange (heavy)
#   8 bars   → red (max)
if   [ "$BARS" -le 3 ]; then COLOR='\033[92m'
elif [ "$BARS" -le 5 ]; then COLOR='\033[93m'
elif [ "$BARS" -le 7 ]; then COLOR='\033[33m'
else                          COLOR='\033[91m'
fi
RESET='\033[0m'
DIM='\033[90m'

FILLED=""
EMPTY=""
i=0
while [ $i -lt "$BARS" ]; do FILLED="${FILLED}▓"; i=$((i + 1)); done
i=$BARS
while [ $i -lt 8 ]; do EMPTY="${EMPTY}░"; i=$((i + 1)); done

printf '%b%s%b%b%s%b' "$COLOR" "$FILLED" "$RESET" "$DIM" "$EMPTY" "$RESET"
