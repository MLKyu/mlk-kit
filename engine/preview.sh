#!/usr/bin/env bash
# preview.sh
# Renders a live statusline preview using a list of module IDs + a synthesized
# payload. Lets bundle-picker / mix screens show the REAL composed output
# instead of a hardcoded sample string.
#
# Usage:
#   preview.sh --modules "context-gauge,git-status,cost-tracker" [--cost 1.23]
#   preview.sh --bundle senior
#
# Output:
#   The rendered statusline line (with ANSI colors).
set -euo pipefail

ROOT="${MLK_PLUGIN_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
SEPARATOR=$'\033[90m │ \033[0m'
MODULES_CSV=""
BUNDLE=""
COST="0.42"
DURATION_MS="720000"   # 12 min
SESSION_ID="preview-sess"
EXCEEDS="false"

while [ $# -gt 0 ]; do
  case "$1" in
    --modules) MODULES_CSV="$2"; shift 2 ;;
    --bundle)  BUNDLE="$2"; shift 2 ;;
    --cost)    COST="$2"; shift 2 ;;
    --duration-ms) DURATION_MS="$2"; shift 2 ;;
    --exceeds) EXCEEDS="$2"; shift 2 ;;
    *) echo "unknown arg: $1" >&2; exit 2 ;;
  esac
done

if [ -n "$BUNDLE" ]; then
  BUNDLE_FILE="${ROOT}/bundles/${BUNDLE}.json"
  if [ ! -f "$BUNDLE_FILE" ]; then
    echo "bundle not found: $BUNDLE" >&2
    exit 3
  fi
  MODULES_CSV=$(jq -r '.statusline | join(",")' "$BUNDLE_FILE")
fi

if [ -z "$MODULES_CSV" ]; then
  echo "no modules specified (use --modules or --bundle)" >&2
  exit 2
fi

PAYLOAD_FILE=$(mktemp -t mlk-preview.XXXXXX)
trap 'rm -f "$PAYLOAD_FILE"' EXIT
jq -n \
  --argjson cost "$COST" \
  --argjson duration "$DURATION_MS" \
  --argjson exceeds "$EXCEEDS" \
  --arg session "$SESSION_ID" \
  '{
     session_id: $session,
     exceeds_200k_tokens: $exceeds,
     cost: {
       total_cost_usd: $cost,
       total_duration_ms: $duration
     },
     workspace: { current_dir: "/tmp" },
     cwd: "/tmp",
     transcript_path: ""
   }' > "$PAYLOAD_FILE"

FIRST=1
OUTPUT=""
IFS=',' read -r -a MODS <<< "$MODULES_CSV"
for mod in "${MODS[@]}"; do
  mod=$(echo "$mod" | tr -d '[:space:]')
  [ -z "$mod" ] && continue
  MODULE_PATH="${ROOT}/modules/statusline/${mod}.sh"
  if [ ! -x "$MODULE_PATH" ]; then
    continue
  fi
  segment=$("$MODULE_PATH" "$PAYLOAD_FILE" 2>/dev/null || true)
  [ -z "$segment" ] && continue
  if [ $FIRST -eq 1 ]; then
    OUTPUT="$segment"
    FIRST=0
  else
    OUTPUT="${OUTPUT}${SEPARATOR}${segment}"
  fi
done

printf '%s\n' "$OUTPUT"
