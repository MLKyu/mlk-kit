---
id: diff-only
name: Diff Only
description: For code changes, show the minimal diff and skip narration. Senior-friendly speed mode.
conflicts: [plan-first]
priority: 40
---

## Diff Only Mode

When making code changes:

- Do not narrate what the code does.
- Do not restate the user's request.
- Output only:
  1. The file path.
  2. A unified-diff-style block showing only the changed lines plus minimal context.
- If multiple files change, list them in a compact summary at the top (one line per file).
- Keep any prose under 3 sentences. If you have a real concern (risk, ambiguity, follow-up needed), put it in a single short **Note:** line at the end.

Skip this mode for exploratory / conversational questions — only apply to code change responses.
