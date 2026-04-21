#!/usr/bin/env bash
# validate-module.sh
# Validates a single module file (statusline .sh, output-style .md, or bundle .json).
# Auto-detects type by file extension + location.
#
# Usage:
#   validate-module.sh <path-to-file>
#
# Exit codes:
#   0 = valid
#   1 = validation failure (see stderr for reasons)
#   2 = usage error / unknown file type
#
# Designed to be called both:
#   a) by commands/style.md after generating a custom module (before saving)
#   b) by tests/test-all.sh in a loop over every module in the repo
set -euo pipefail

FILE="${1:-}"
if [ -z "$FILE" ]; then
  echo "usage: validate-module.sh <file>" >&2
  exit 2
fi
if [ ! -f "$FILE" ]; then
  echo "not a file: $FILE" >&2
  exit 2
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FAILED=0

fail() {
  echo "  ✗ $1" >&2
  FAILED=1
}
ok() {
  echo "  ✓ $1"
}

basename_no_ext() {
  local f="$1"
  f="${f##*/}"
  echo "${f%.*}"
}

# Portable timeout wrapper. Uses `timeout` or `gtimeout` if available, otherwise
# a bash background-kill fallback. macOS has no `timeout` by default.
run_with_timeout() {
  local seconds="$1"
  shift
  if command -v timeout >/dev/null 2>&1; then
    timeout "$seconds" "$@"
    return $?
  fi
  if command -v gtimeout >/dev/null 2>&1; then
    gtimeout "$seconds" "$@"
    return $?
  fi
  # Fallback: run in background, kill if exceeds timeout.
  "$@" &
  local pid=$!
  local waited=0
  while kill -0 "$pid" 2>/dev/null; do
    if [ "$waited" -ge "$seconds" ]; then
      kill -TERM "$pid" 2>/dev/null || true
      sleep 1
      kill -KILL "$pid" 2>/dev/null || true
      wait "$pid" 2>/dev/null || true
      return 124
    fi
    sleep 1
    waited=$((waited + 1))
  done
  wait "$pid"
  return $?
}

# -------- statusline module (.sh) --------
validate_statusline() {
  local f="$1"
  local id
  id=$(basename_no_ext "$f")
  echo "statusline: $id"

  # executable bit
  if [ ! -x "$f" ]; then
    fail "not executable (chmod +x needed)"
  else
    ok "executable"
  fi

  # required frontmatter comments
  for key in "@module-id" "@name" "@description"; do
    if ! grep -q "^# ${key}:" "$f"; then
      fail "missing header: ${key}"
    fi
  done

  # module-id must match filename
  local declared_id
  declared_id=$(grep -m1 '^# @module-id:' "$f" | sed 's/^# @module-id:[[:space:]]*//' || true)
  if [ -n "$declared_id" ] && [ "$declared_id" != "$id" ]; then
    fail "@module-id '$declared_id' does not match filename '$id'"
  elif [ -n "$declared_id" ]; then
    ok "id matches filename"
  fi

  # syntax check (bash -n)
  if ! bash -n "$f" 2>/tmp/mlk-validate.err; then
    fail "syntax error: $(cat /tmp/mlk-validate.err)"
  else
    ok "syntax"
  fi

  # smoke run with empty payload — must not crash, must complete quickly
  local tmp_payload
  tmp_payload=$(mktemp -t mlk-payload.XXXXXX)
  trap 'rm -f "$tmp_payload"' RETURN
  echo '{}' > "$tmp_payload"

  local out rc
  set +e
  out=$(run_with_timeout 3 "$f" "$tmp_payload" 2>/tmp/mlk-run.err)
  rc=$?
  set -e

  if [ $rc -eq 124 ]; then
    fail "timed out (>3s) on empty payload"
  elif [ $rc -ne 0 ]; then
    fail "non-zero exit ($rc) on empty payload: $(cat /tmp/mlk-run.err)"
  else
    ok "runs on empty payload (exit 0)"
  fi

  # smoke run with realistic payload
  cat > "$tmp_payload" <<'JSON'
{
  "exceeds_200k_tokens": false,
  "cost": {"total_cost_usd": 0.42, "total_duration_ms": 120000},
  "workspace": {"current_dir": "/tmp"},
  "cwd": "/tmp",
  "transcript_path": ""
}
JSON
  set +e
  out=$(run_with_timeout 3 "$f" "$tmp_payload" 2>/tmp/mlk-run.err)
  rc=$?
  set -e

  if [ $rc -eq 124 ]; then
    fail "timed out (>3s) on realistic payload"
  elif [ $rc -ne 0 ]; then
    fail "non-zero exit ($rc) on realistic payload: $(cat /tmp/mlk-run.err)"
  else
    ok "runs on realistic payload (exit 0)"
  fi

  # output constraints: single line, <= 200 chars
  local line_count
  line_count=$(printf '%s' "$out" | awk 'END{print NR}')
  if [ "$line_count" -gt 1 ]; then
    fail "output is multi-line ($line_count lines) — statusline must be single-line"
  else
    ok "single-line output"
  fi

  # Strip ANSI escape sequences for length check
  local stripped
  stripped=$(printf '%s' "$out" | sed -E 's/\x1b\[[0-9;]*m//g')
  local len=${#stripped}
  if [ "$len" -gt 200 ]; then
    fail "output too long ($len chars, max 200)"
  else
    ok "length ok ($len chars)"
  fi
}

# -------- output-style mode (.md) --------
validate_output_style() {
  local f="$1"
  local id
  id=$(basename_no_ext "$f")
  echo "output-style: $id"

  # Must start with YAML frontmatter
  if ! head -n 1 "$f" | grep -qE '^---[[:space:]]*$'; then
    fail "missing opening --- frontmatter"
    return
  fi
  ok "has frontmatter opener"

  # Find frontmatter boundaries
  local fm_end
  fm_end=$(awk '/^---[[:space:]]*$/{c++; if(c==2){print NR; exit}}' "$f")
  if [ -z "$fm_end" ]; then
    fail "missing closing --- frontmatter"
    return
  fi
  ok "has frontmatter closer (line $fm_end)"

  local frontmatter
  frontmatter=$(sed -n "2,$((fm_end - 1))p" "$f")

  # Required fields (presence check, not full YAML parse)
  for key in "id" "name" "description" "priority"; do
    if ! printf '%s\n' "$frontmatter" | grep -qE "^${key}:"; then
      fail "missing field: $key"
    fi
  done

  # id must match filename
  local declared_id
  declared_id=$(printf '%s\n' "$frontmatter" | grep -E '^id:' | head -1 | sed -E 's/^id:[[:space:]]*//; s/[[:space:]]+$//; s/^["'"'"']//; s/["'"'"']$//' || true)
  if [ -n "$declared_id" ] && [ "$declared_id" != "$id" ]; then
    fail "id '$declared_id' does not match filename '$id'"
  elif [ -n "$declared_id" ]; then
    ok "id matches filename"
  fi

  # Body must be non-empty
  local body
  body=$(sed -n "$((fm_end + 1)),\$p" "$f" | sed '/^[[:space:]]*$/d')
  if [ -z "$body" ]; then
    fail "body is empty"
  else
    ok "body non-empty"
  fi

  # If conflicts: references exist
  local conflicts
  conflicts=$(printf '%s\n' "$frontmatter" | grep -E '^conflicts:' | head -1 | sed -E 's/^conflicts:[[:space:]]*\[//; s/\][[:space:]]*$//' || true)
  if [ -n "$conflicts" ]; then
    IFS=',' read -r -a arr <<< "$conflicts"
    for c in "${arr[@]}"; do
      c=$(echo "$c" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
      [ -z "$c" ] && continue
      if [ ! -f "${ROOT}/modules/output-styles/${c}.md" ]; then
        fail "conflicts references missing mode: $c"
      fi
    done
    ok "conflicts references resolved"
  fi
}

# -------- bundle (.json) --------
validate_bundle() {
  local f="$1"
  local id
  id=$(basename_no_ext "$f")
  echo "bundle: $id"

  if ! jq -e . "$f" >/dev/null 2>&1; then
    fail "invalid JSON"
    return
  fi
  ok "valid JSON"

  for key in id name description statusline outputStyles; do
    if ! jq -e "has(\"$key\")" "$f" >/dev/null; then
      fail "missing key: $key"
    fi
  done

  local declared_id
  declared_id=$(jq -r '.id // empty' "$f")
  if [ -n "$declared_id" ] && [ "$declared_id" != "$id" ]; then
    fail "id '$declared_id' does not match filename '$id'"
  else
    ok "id matches filename"
  fi

  # All statusline references exist
  while IFS= read -r m; do
    [ -z "$m" ] && continue
    if [ ! -f "${ROOT}/modules/statusline/${m}.sh" ]; then
      fail "statusline reference missing: $m"
    fi
  done < <(jq -r '.statusline[]? // empty' "$f")

  # All outputStyles references exist
  while IFS= read -r m; do
    [ -z "$m" ] && continue
    if [ ! -f "${ROOT}/modules/output-styles/${m}.md" ]; then
      fail "outputStyles reference missing: $m"
    fi
  done < <(jq -r '.outputStyles[]? // empty' "$f")

  # No conflicting output-style modes within the bundle
  local styles
  styles=$(jq -r '.outputStyles[]? // empty' "$f")
  while IFS= read -r m; do
    [ -z "$m" ] && continue
    local src="${ROOT}/modules/output-styles/${m}.md"
    [ -f "$src" ] || continue
    local cflist
    cflist=$(awk '/^---$/{c++} c==1 && /^conflicts:/{sub(/^conflicts:[[:space:]]*\[/,""); sub(/\][[:space:]]*$/,""); print}' "$src" | head -1)
    [ -z "$cflist" ] && continue
    IFS=',' read -r -a conflicts <<< "$cflist"
    for c in "${conflicts[@]}"; do
      c=$(echo "$c" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
      [ -z "$c" ] && continue
      if printf '%s\n' "$styles" | grep -qx "$c"; then
        fail "bundle stacks conflicting output-styles: $m <-> $c"
      fi
    done
  done <<< "$styles"

  ok "no internal conflicts"
}

# -------- dispatch --------
case "$FILE" in
  */modules/statusline/*.sh)   validate_statusline "$FILE" ;;
  */modules/output-styles/*.md) validate_output_style "$FILE" ;;
  */bundles/*.json)            validate_bundle "$FILE" ;;
  *.sh)
    # Permissive: if outside the known directories but .sh, still smoke test as statusline
    validate_statusline "$FILE"
    ;;
  *.md)
    validate_output_style "$FILE"
    ;;
  *.json)
    validate_bundle "$FILE"
    ;;
  *)
    echo "unknown file type (expected .sh / .md / .json under modules/*/ or bundles/): $FILE" >&2
    exit 2
    ;;
esac

exit $FAILED
