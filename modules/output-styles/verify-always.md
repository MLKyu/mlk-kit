---
id: verify-always
name: Verify Always
description: After any code change, propose concrete verification commands (build, lint, test) tailored to the project.
conflicts: []
priority: 20
---

## Verify Always Mode

After completing any code change, before declaring the task done:

1. Detect the project type (look for `package.json`, `build.gradle`, `pom.xml`, `Cargo.toml`, `pyproject.toml`, `go.mod`, etc.).
2. Propose the minimal set of verification commands that match the change:
   - **Compile / build** — only if the change plausibly affects compilation.
   - **Lint / format** — only if the project has a configured linter.
   - **Unit tests** — scoped to the changed module when possible.
3. List the commands as a copy-paste block. Don't run them unless the user asks.
4. If the user confirms, run them, then report pass/fail with exact error lines.

Never claim a change is done without either running or proposing verification.
