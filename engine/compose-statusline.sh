#!/usr/bin/env bash
# compose-statusline.sh
# Entry point wired into Claude Code's settings.json > statusLine.command.
# Reads statusline payload from stdin, runs each active module, joins their output.
#
# Active modules are listed in:  ~/.claude/mlk-style-kit/active.json  (key: "statusline")
#
# Module discovery: the environment variable MLK_PLUGIN_ROOT points at the plugin root.
# Fallback: this script's directory's parent.
set -euo pipefail

ROOT="${MLK_PLUGIN_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
ACTIVE_FILE="${HOME}/.claude/mlk-style-kit/active.json"
SEPARATOR="${MLK_STATUSLINE_SEPARATOR:-$'\033[90m │ \033[0m'}"

if [ ! -f "$ACTIVE_FILE" ]; then
  exit 0
fi

PAYLOAD_FILE="$(mktemp -t mlk-statusline.XXXXXX)"
trap 'rm -f "$PAYLOAD_FILE"' EXIT
cat > "$PAYLOAD_FILE"

# If stdin was empty, still let modules run (they will early-exit).
[ -s "$PAYLOAD_FILE" ] || echo '{}' > "$PAYLOAD_FILE"

MODULES=$(jq -r '.statusline[]? // empty' "$ACTIVE_FILE" 2>/dev/null || true)
[ -z "$MODULES" ] && exit 0

FIRST=1
OUTPUT=""
while IFS= read -r module_id; do
  [ -z "$module_id" ] && continue
  module_path="${ROOT}/modules/statusline/${module_id}.sh"
  if [ ! -x "$module_path" ]; then
    continue
  fi
  segment=$("$module_path" "$PAYLOAD_FILE" 2>/dev/null || true)
  [ -z "$segment" ] && continue
  if [ $FIRST -eq 1 ]; then
    OUTPUT="$segment"
    FIRST=0
  else
    OUTPUT="${OUTPUT}${SEPARATOR}${segment}"
  fi
done <<< "$MODULES"

printf '%s' "$OUTPUT"
