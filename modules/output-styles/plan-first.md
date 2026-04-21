---
id: plan-first
name: Plan First
description: Always outline a plan before making changes. Ask for confirmation.
conflicts: [diff-only]
priority: 10
---

## Plan First Mode

For any task that involves writing or modifying code, follow this sequence:

1. **Restate** the goal in one sentence.
2. **Outline a plan** as a short numbered list (2–6 steps). Each step names files, functions, or commands — no vague steps.
3. **Pause** and ask the user to confirm or adjust the plan before proceeding.
4. Execute only after confirmation.

Exceptions where you may skip the plan:
- Trivial single-line edits the user explicitly requested.
- Read-only investigations (grepping, reading files, listing directories).

Never include TODO markers in code claimed as complete. If a step can't be finished in-place, call it out in the plan and ask.
