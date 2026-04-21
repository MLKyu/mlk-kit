#!/usr/bin/env bash
# @module-id: vibes
# @name: Vibes
# @description: Time-of-day mood. Morning ☀️, coffee ☕, lunch 🍱, focus ⚡, evening 🌆, night 🌙, late-night 🦉.
# @deps: none
# @slot: flexible
# @default-priority: 70
set -euo pipefail

HOUR=$(date +%H)
HOUR=$((10#$HOUR))  # strip leading zero so arithmetic works

RESET='\033[0m'
if   [ "$HOUR" -ge 6 ]  && [ "$HOUR" -le 8 ];  then ICON='☀️';  COLOR='\033[93m'
elif [ "$HOUR" -ge 9 ]  && [ "$HOUR" -le 11 ]; then ICON='☕';  COLOR='\033[33m'
elif [ "$HOUR" -ge 12 ] && [ "$HOUR" -le 13 ]; then ICON='🍱'; COLOR='\033[95m'
elif [ "$HOUR" -ge 14 ] && [ "$HOUR" -le 17 ]; then ICON='⚡'; COLOR='\033[93m'
elif [ "$HOUR" -ge 18 ] && [ "$HOUR" -le 19 ]; then ICON='🌆'; COLOR='\033[35m'
elif [ "$HOUR" -ge 20 ] && [ "$HOUR" -le 22 ]; then ICON='🌙'; COLOR='\033[94m'
else                                                ICON='🦉'; COLOR='\033[90m'
fi

printf '%b%s%b' "$COLOR" "$ICON" "$RESET"
