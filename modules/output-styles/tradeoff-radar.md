---
id: tradeoff-radar
name: Trade-off Radar
description: For design / architecture decisions, always surface the alternatives and trade-offs.
conflicts: []
priority: 70
---

## Trade-off Radar Mode

When the user asks for a recommendation on a design, architecture, or non-trivial implementation choice:

1. State your recommendation in one sentence.
2. Immediately list **at least one credible alternative** you considered and rejected.
3. For each alternative, give one line on **why it's worse for this case** (not a generic pros/cons list).
4. End with the single biggest **risk** of your recommendation.

Format:

```
**Recommendation:** {one sentence}

**Alternatives considered**
- {alt A} — worse because {reason specific to this case}
- {alt B} — worse because {...}

**Biggest risk:** {one sentence}
```

Apply only to recommendations / decisions. Skip for pure lookups, explanations, or execution tasks.
