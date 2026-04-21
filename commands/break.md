---
description: "Mark a break — resets the session-timer anchor so the statusline timer starts from 0 again."
argument-hint: "[status]"
---

# /break — MLK Kit

Reset the session timer after a real break. Used with the `session-timer` statusline module.

## Language

Detect the user's current conversation language from their most recent message and respond in that language. Keep identifiers in English.

## Behavior

Dispatch based on `$ARGUMENTS`:

- **`status`** (or `상태` / `확인`) → run `"${CLAUDE_PLUGIN_ROOT}/engine/break.sh" status` and report:
  - `{"status":"no-anchor"}` → no timer state yet (the `session-timer` statusline module hasn't rendered). Tell the user plainly that the timer hasn't started tracking yet and will begin once the statusline renders at least once.
  - `{"status":"ok", "elapsed_minutes":N, ...}` → show "⏱ 세션 시작 / 마지막 브레이크로부터 N분" in the user's language.
- **empty / anything else** → run `"${CLAUDE_PLUGIN_ROOT}/engine/break.sh" reset` and report:
  - `☕ 타이머가 리셋되었습니다. 좋은 휴식 되세요!` (translated)

## Execution rules

1. Always invoke the helper script with its absolute path via `${CLAUDE_PLUGIN_ROOT}`. Do not try to write the anchor file yourself.
2. If the helper exits non-zero, show its stderr verbatim plus a one-line human explanation.
3. This command does not interact further after reporting the result — it's a one-shot. No menu, no follow-up prompts.
