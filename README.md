# MLK Kit

Customize Claude Code's terminal UI (statusline) and response style via **composable modules** and **curated bundles**.

> One `/mlk-kit:style` command. Mix & match modules, pick a bundle, or ask AI to generate something custom.

---

## Features

- **Statusline modules** — Toggle features like context gauge, git status, session timer, PR queue, focus topic, and more.
- **Output style modes** — Stackable response behaviors: plan-first, verify-always, honest-mode, diff-only, session-recap, etc.
- **Recommended bundles** — Pre-curated combos (Senior, Junior-friendly, Speedrun, Debug-focus, ...).
- **Custom generation** — Describe what you want, AI generates a new module/mode, preview, then apply.
- **Language-adaptive UI** — `/style` responds in whatever language you're currently using.
- **Dry-run & undo** — Preview changes before applying; roll back with `/style undo`.
- **Isolated** — Never touches your personal `~/.claude/` or project `.claude/` configs during development.

---

## Requirements

- [Claude Code](https://docs.claude.com/en/docs/claude-code) CLI
- `bash` 4+ (the engine scripts use `set -euo pipefail` and modern arrays)
- [`jq`](https://stedolan.github.io/jq/) (JSON processing for engine + modules)
- macOS or Linux (the stats engine uses `date -v-1d` with a Linux fallback)

On macOS:
```bash
brew install jq
```

---

## Installation

### From GitHub (recommended)

Inside Claude Code:
```
/plugin marketplace add MLKyu/mlk-kit
/plugin install mlk-kit
```

### Update to the latest release

```
/plugin update mlk-kit
```

### Uninstall

```
/plugin uninstall mlk-kit
/plugin marketplace remove mlk-kit
```

### Local development (contributing / hacking on the source)

Clone the repo and load it in session-scope:
```bash
git clone https://github.com/MLKyu/mlk-kit.git
claude --plugin-dir ./mlk-kit
```
No files are modified outside the plugin directory. Close the session to "uninstall."

---

## Usage

All commands are namespaced under the plugin:

```
/mlk-kit:style              # open the main menu
/mlk-kit:style undo         # revert to previous config
/mlk-kit:style preview      # dry-run the current selection without applying
/mlk-kit:style reset        # restore Claude Code defaults
```

### Main menu flow

1. **Recommended bundles** — one-click apply
2. **Mix modules** — pick statusline modules + output-style modes individually
3. **My saved configs** — load / save named combos
4. **Custom** — describe what you want, AI generates it
5. **Random** — let fate decide today's vibe

---

## Module Library

### Statusline modules
See [`modules/statusline/`](./modules/statusline) — each module is an independent shell fragment that prints a segment.

### Output-style modes
See [`modules/output-styles/`](./modules/output-styles) — each mode is a markdown fragment appended to the effective system prompt.

### Bundles
See [`bundles/`](./bundles) — JSON files listing which modules/modes each bundle activates.

---

## Also in this repo: MLK Guard

A separate plugin that stops Claude Code from editing protected files or piling up oversized changes. See [`plugins/mlk-guard`](./plugins/mlk-guard).

```
/plugin install mlk-guard@mlk-kit
```

---

## Design Principles

1. **Composable, not preset-heavy.** Small modules combine into infinite configurations.
2. **Zero surprise.** Every change is previewable and reversible.
3. **Isolated by default.** The plugin repo never writes into personal/project `.claude/` during development — only at install/activation time, and only with user confirmation.
4. **Localization-aware at runtime.** Docs are English, but the user-facing prompt adapts to the active conversation language.

See [`docs/DESIGN.md`](./docs/DESIGN.md) for the full design doc.

---

## Contributing

- Add a new statusline module: drop a `.sh` file in `modules/statusline/` with a frontmatter header (see existing modules).
- Add a new output-style mode: drop a `.md` file in `modules/output-styles/`.
- Add a bundle: drop a `.json` file in `bundles/` referencing module IDs.

---

## License

[MIT](./LICENSE) © 2026 MLKyu
