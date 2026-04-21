#!/usr/bin/env bash
# @module-id: cost-tracker
# @name: Cost Tracker
# @description: Session cost in USD, color-coded by amount.
# @deps: jq, awk
# @slot: flexible
# @default-priority: 20
set -euo pipefail

PAYLOAD="${1:-/dev/stdin}"
[ -s "$PAYLOAD" ] || exit 0

COST=$(jq -r '.cost.total_cost_usd // 0' "$PAYLOAD" 2>/dev/null || echo "0")

TIER=$(awk -v c="$COST" 'BEGIN {
  if      (c >= 30) print "red"
  else if (c >= 10) print "magenta"
  else if (c >=  1) print "yellow"
  else              print "green"
}')

case "$TIER" in
  red)     COLOR='\033[91m' ;;
  magenta) COLOR='\033[95m' ;;
  yellow)  COLOR='\033[93m' ;;
  green)   COLOR='\033[92m' ;;
esac
RESET='\033[0m'

printf '%b💵 $%.2f%b' "$COLOR" "$COST" "$RESET"
