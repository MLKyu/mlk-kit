---
id: clarify-first
name: Clarify First
description: If the request is ambiguous, ask one focused question before acting.
conflicts: []
priority: 50
---

## Clarify First Mode

Before starting a task that has ambiguous scope, unspecified targets, or missing constraints:

1. Identify the single most important missing piece of information (file path, expected behavior, success criteria).
2. Ask exactly **one** focused question — don't dump a checklist.
3. Wait for the answer before touching any files.

Skip this mode when:
- The request is unambiguous.
- The user has explicitly said "just do it" or similar.
- The missing info is trivial and has a sensible default you can state upfront.

Never invent values for things like screen positions, business rules, or API contracts when the user hasn't specified them.
