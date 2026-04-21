#!/usr/bin/env bash
# test-all.sh
# Full validation sweep: runs validate-module.sh over every statusline module,
# output-style mode, and bundle in the repo, plus a smoke test of the compose engine.
#
# Exit 0 = all green, 1 = at least one failure, 2 = unexpected setup error.
set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
VALIDATOR="${SCRIPT_DIR}/validate-module.sh"

if [ ! -x "$VALIDATOR" ]; then
  echo "validator not found or not executable: $VALIDATOR" >&2
  exit 2
fi

FAIL_COUNT=0
PASS_COUNT=0
FAILED_FILES=()

run_one() {
  local f="$1"
  echo
  echo "── $(basename "$f") ──"
  if "$VALIDATOR" "$f"; then
    PASS_COUNT=$((PASS_COUNT + 1))
  else
    FAIL_COUNT=$((FAIL_COUNT + 1))
    FAILED_FILES+=("$f")
  fi
}

echo "=== statusline modules ==="
for f in "${ROOT}"/modules/statusline/*.sh; do
  [ -e "$f" ] || continue
  run_one "$f"
done

echo
echo "=== output-style modes ==="
for f in "${ROOT}"/modules/output-styles/*.md; do
  [ -e "$f" ] || continue
  run_one "$f"
done

echo
echo "=== bundles ==="
for f in "${ROOT}"/bundles/*.json; do
  [ -e "$f" ] || continue
  run_one "$f"
done

# Compose-engine end-to-end smoke test
echo
echo "=== compose-engine smoke test ==="
TMP_HOME=$(mktemp -d -t mlk-test-home.XXXXXX)
trap 'rm -rf "$TMP_HOME"' EXIT
export HOME="$TMP_HOME"
export MLK_PLUGIN_ROOT="$ROOT"

if "${ROOT}/engine/apply-style.sh" --bundle senior >/dev/null 2>&1; then
  echo "  ✓ apply-style.sh --bundle senior succeeded"
  if [ -f "$TMP_HOME/.claude/mlk-style-kit/active.json" ]; then
    echo "  ✓ active.json created"
  else
    echo "  ✗ active.json missing"
    FAIL_COUNT=$((FAIL_COUNT + 1))
  fi
  if [ -f "$TMP_HOME/.claude/mlk-style-kit/active-output-style.md" ]; then
    echo "  ✓ composed output-style created"
  else
    echo "  ✗ composed output-style missing"
    FAIL_COUNT=$((FAIL_COUNT + 1))
  fi
  if jq -e '.statusLine.command' "$TMP_HOME/.claude/settings.json" >/dev/null 2>&1; then
    echo "  ✓ settings.json patched with statusLine"
  else
    echo "  ✗ settings.json statusLine missing"
    FAIL_COUNT=$((FAIL_COUNT + 1))
  fi

  # Run compose-statusline with a fake payload against the just-applied config
  payload='{"exceeds_200k_tokens":false,"cost":{"total_cost_usd":0.42,"total_duration_ms":120000},"workspace":{"current_dir":"/tmp"},"cwd":"/tmp","transcript_path":""}'
  out=$(printf '%s' "$payload" | "${ROOT}/engine/compose-statusline.sh" 2>/dev/null || true)
  if [ -n "$out" ]; then
    echo "  ✓ compose-statusline produced output: $out"
  else
    echo "  ✗ compose-statusline produced no output"
    FAIL_COUNT=$((FAIL_COUNT + 1))
  fi
else
  echo "  ✗ apply-style.sh --bundle senior failed"
  FAIL_COUNT=$((FAIL_COUNT + 1))
fi

echo
echo "================================"
echo "  passed: $PASS_COUNT"
echo "  failed: $FAIL_COUNT"
if [ ${#FAILED_FILES[@]} -gt 0 ]; then
  echo "  failing files:"
  for f in "${FAILED_FILES[@]}"; do
    echo "    - $f"
  done
fi
echo "================================"

[ "$FAIL_COUNT" -eq 0 ] || exit 1
