#!/usr/bin/env bash
# stats.sh
# Tracks MLK Kit usage, streaks, favorite bundle, and unlocks achievements.
#
# Usage:
#   stats.sh record-invocation
#   stats.sh record-apply <bundle-id>
#   stats.sh record-event <event-id>       # e.g., 'undo', 'reset', 'rehatch'
#   stats.sh show                           # prints the stats file as JSON
#   stats.sh strip                          # prints a one-line human summary
#   stats.sh check-unlocks                  # returns JSON list of NEW achievements unlocked this call
#
# State: ${CLAUDE_PLUGIN_DATA}/stats.json
set -euo pipefail

DATA_DIR="${CLAUDE_PLUGIN_DATA:-${HOME}/.claude/plugins/data/mlk-kit}"
mkdir -p "$DATA_DIR"
STATS_FILE="${DATA_DIR}/stats.json"

now_iso() { date -u +%Y-%m-%dT%H:%M:%SZ; }
today_local() { date +%Y-%m-%d; }
hour_local() { date +%H | sed 's/^0//' ; }

init_stats() {
  if [ ! -f "$STATS_FILE" ]; then
    jq -n --arg now "$(now_iso)" --arg today "$(today_local)" '{
      version: 1,
      total_invocations: 0,
      total_applies: 0,
      first_use: $now,
      last_use: $now,
      last_use_date: $today,
      streak_days: 0,
      favorite_bundle: null,
      bundle_counts: {},
      event_counts: {},
      achievements: []
    }' > "$STATS_FILE"
  fi
}

read_stats() { cat "$STATS_FILE"; }
write_stats() { local tmp; tmp=$(mktemp); cat > "$tmp"; mv "$tmp" "$STATS_FILE"; }

update_streak() {
  local today yesterday
  today=$(today_local)
  yesterday=$(date -v-1d +%Y-%m-%d 2>/dev/null || date -d 'yesterday' +%Y-%m-%d 2>/dev/null || echo "")
  read_stats | jq \
    --arg today "$today" \
    --arg yesterday "$yesterday" \
    '
      if .last_use_date == $today then .                       # same day, no change
      elif .last_use_date == $yesterday then .streak_days += 1 # continued streak
      else .streak_days = 1 end                                # streak reset
      | .last_use_date = $today
    ' | write_stats
}

record_invocation() {
  init_stats
  read_stats | jq --arg now "$(now_iso)" '
    .total_invocations += 1
    | .last_use = $now
  ' | write_stats
  update_streak
  check_unlocks >/dev/null
}

record_apply() {
  local bundle="$1"
  init_stats
  read_stats | jq --arg bundle "$bundle" --arg now "$(now_iso)" '
    .total_applies += 1
    | .last_use = $now
    | .bundle_counts[$bundle] = ((.bundle_counts[$bundle] // 0) + 1)
    | .favorite_bundle = (
        .bundle_counts
        | to_entries
        | max_by(.value)
        | .key
      )
  ' | write_stats
  update_streak
  check_unlocks
}

record_event() {
  local event="$1"
  init_stats
  read_stats | jq --arg ev "$event" --arg now "$(now_iso)" '
    .event_counts[$ev] = ((.event_counts[$ev] // 0) + 1)
    | .last_use = $now
  ' | write_stats
}

check_unlocks() {
  init_stats
  local stats existing hour bundle_variety new_unlocks
  stats=$(read_stats)
  existing=$(printf '%s' "$stats" | jq -r '.achievements[]?' | sort -u)
  hour=$(hour_local)
  new_unlocks="[]"

  add_if_new() {
    local id="$1"
    if ! printf '%s\n' "$existing" | grep -qx "$id"; then
      new_unlocks=$(printf '%s' "$new_unlocks" | jq --arg id "$id" '. += [$id]')
      existing=$(printf '%s\n%s' "$existing" "$id")
    fi
  }

  # Rule: first_apply — total_applies >= 1
  if [ "$(printf '%s' "$stats" | jq '.total_applies')" -ge 1 ]; then
    add_if_new "first_apply"
  fi
  # Rule: night_owl — invocation between 23 and 04 local
  if [ "$hour" -ge 23 ] || [ "$hour" -le 4 ]; then
    add_if_new "night_owl"
  fi
  # Rule: early_bird — invocation between 5 and 6 local
  if [ "$hour" -ge 5 ] && [ "$hour" -le 6 ]; then
    add_if_new "early_bird"
  fi
  # Rule: collector — applied at least 3 distinct bundles
  bundle_variety=$(printf '%s' "$stats" | jq '.bundle_counts | length')
  if [ "$bundle_variety" -ge 3 ]; then
    add_if_new "collector"
  fi
  # Rule: streakmaster — streak_days >= 7
  if [ "$(printf '%s' "$stats" | jq '.streak_days')" -ge 7 ]; then
    add_if_new "streakmaster"
  fi
  # Rule: veteran — total_applies >= 10
  if [ "$(printf '%s' "$stats" | jq '.total_applies')" -ge 10 ]; then
    add_if_new "veteran"
  fi
  # Rule: vibe_check — applied 'vibrant' bundle
  if [ "$(printf '%s' "$stats" | jq '.bundle_counts.vibrant // 0')" -ge 1 ]; then
    add_if_new "vibe_check"
  fi
  # Rule: minimalist — applied 'speedrun' bundle
  if [ "$(printf '%s' "$stats" | jq '.bundle_counts.speedrun // 0')" -ge 1 ]; then
    add_if_new "minimalist"
  fi

  # Merge new unlocks into stats.achievements
  if [ "$(printf '%s' "$new_unlocks" | jq 'length')" -gt 0 ]; then
    read_stats | jq --argjson new "$new_unlocks" '
      .achievements = (.achievements + $new | unique)
    ' | write_stats
  fi

  printf '%s' "$new_unlocks"
}

show() {
  init_stats
  read_stats
}

strip() {
  init_stats
  local s
  s=$(read_stats)
  local invocations applies streak fav ach_count
  invocations=$(printf '%s' "$s" | jq '.total_invocations')
  applies=$(printf '%s' "$s" | jq '.total_applies')
  streak=$(printf '%s' "$s" | jq '.streak_days')
  fav=$(printf '%s' "$s" | jq -r '.favorite_bundle // "-"')
  ach_count=$(printf '%s' "$s" | jq '.achievements | length')

  local parts=()
  parts+=("used ${invocations}×")
  [ "$applies" -gt 0 ] && parts+=("applied ${applies}×")
  [ "$streak" -gt 1 ] && parts+=("${streak}-day streak")
  [ "$fav" != "-" ] && parts+=("fav: ${fav}")
  [ "$ach_count" -gt 0 ] && parts+=("🏆 ${ach_count}")

  local IFS=" · "
  printf '%s\n' "${parts[*]}"
}

case "${1:-show}" in
  record-invocation) record_invocation ;;
  record-apply)
    BUNDLE="${2:-unknown}"
    record_apply "$BUNDLE"
    ;;
  record-event)
    EV="${2:-}"
    [ -z "$EV" ] && { echo "usage: stats.sh record-event <event-id>" >&2; exit 2; }
    record_event "$EV"
    ;;
  show)           show ;;
  strip)          strip ;;
  check-unlocks)  check_unlocks ;;
  *) echo "unknown action: $1" >&2; exit 2 ;;
esac
