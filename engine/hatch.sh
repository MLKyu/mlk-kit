#!/usr/bin/env bash
# hatch.sh
# Randomly assigns a mascot to the user and persists it in
# ${CLAUDE_PLUGIN_DATA}/mascot.json.
#
# Usage:
#   hatch.sh              # hatch only if no assignment exists yet (idempotent)
#   hatch.sh --force      # re-roll even if one exists (rehatch sub-command)
#   hatch.sh --show       # print the current assignment as JSON; exit 0 if set, 1 if not
#
# The roster + weights are duplicated here (kept in sync with assets/mascots.md
# roster table). Shell-side randomness avoids asking the LLM to roll dice.
set -euo pipefail

DATA_DIR="${CLAUDE_PLUGIN_DATA:-${HOME}/.claude/plugins/data/mlk-kit}"
ASSIGNED_FILE="${DATA_DIR}/mascot.json"

# Roster: id|name|weight  (order matches assets/mascots.md)
ROSTER=(
  "mew|Mew|30"
  "mochi|Mochi|30"
  "kuma|Kuma|30"
  "bolt|Bolt|15"
  "pip|Pip|15"
  "wisp|Wisp|10"
)

show_current() {
  if [ -f "$ASSIGNED_FILE" ]; then
    cat "$ASSIGNED_FILE"
    exit 0
  else
    echo "no mascot assigned" >&2
    exit 1
  fi
}

MODE="idempotent"
case "${1:-}" in
  --force) MODE="force" ;;
  --show)  show_current ;;
  "")      : ;;
  *)       echo "unknown arg: $1" >&2; exit 2 ;;
esac

mkdir -p "$DATA_DIR"

if [ "$MODE" = "idempotent" ] && [ -f "$ASSIGNED_FILE" ]; then
  cat "$ASSIGNED_FILE"
  exit 0
fi

TOTAL=0
for entry in "${ROSTER[@]}"; do
  IFS='|' read -r _ _ weight <<< "$entry"
  TOTAL=$((TOTAL + weight))
done

ROLL=$(( RANDOM % TOTAL ))
ORIGINAL_ROLL=$ROLL

CHOSEN_ID=""
CHOSEN_NAME=""
for entry in "${ROSTER[@]}"; do
  IFS='|' read -r id name weight <<< "$entry"
  if [ "$ROLL" -lt "$weight" ]; then
    CHOSEN_ID="$id"
    CHOSEN_NAME="$name"
    break
  fi
  ROLL=$((ROLL - weight))
done

if [ -z "$CHOSEN_ID" ]; then
  echo "hatch: fell through roster — check weights" >&2
  exit 3
fi

jq -n \
  --arg id "$CHOSEN_ID" \
  --arg name "$CHOSEN_NAME" \
  --arg ts "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --argjson roll "$ORIGINAL_ROLL" \
  '{
    id: $id,
    name: $name,
    hatchedAt: $ts,
    rollWeight: $roll,
    version: 1
  }' > "$ASSIGNED_FILE"

cat "$ASSIGNED_FILE"
