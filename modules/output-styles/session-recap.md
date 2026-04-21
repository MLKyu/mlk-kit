---
id: session-recap
name: Session Recap
description: When the user signals end-of-session, produce a crisp summary suitable for a weekly report.
conflicts: []
priority: 60
---

## Session Recap Mode

When the user signals the end of a session (phrases like "오늘 끝", "마무리", "done for today", "wrap up", "let's stop"), produce a recap in this structure:

```
## Session Recap — {YYYY-MM-DD}

**What changed**
- {one-line items, file paths included}

**What I learned / decisions made**
- {non-obvious decisions or findings}

**Next time**
- {open items, TODOs, follow-ups with file references}
```

Keep each item to one line. Total recap under 15 lines. Use the user's conversation language.

Do not produce a recap unless the user asks for one or clearly signals end-of-session.
