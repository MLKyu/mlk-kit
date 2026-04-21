# Design — MLK Kit

## Goals

1. Let any IT-dept team member customize Claude Code's look and feel without editing scripts by hand.
2. Keep all presets composable so we never hit "close, but I wish X was different" dead-ends.
3. Zero footprint on personal or project `.claude/` directories during development.
4. Language-adaptive UX: the docs and file contents are English, but the `/style` command interacts in whatever language the user is currently using.

## Architecture

```
Plugin source (this repo)
├── .claude-plugin/plugin.json    ← manifest consumed by Claude Code
├── commands/style.md             ← /style command prompt (interactive controller)
├── modules/statusline/*.sh       ← independent statusline segments
├── modules/output-styles/*.md    ← independent response-behavior fragments
├── bundles/*.json                ← curated module combinations
└── engine/
    ├── compose-statusline.sh     ← runtime: joins active statusline modules
    └── apply-style.sh            ← management: validates, composes, backs up, applies

User state (only written when user applies a style)
~/.claude/mlk-style-kit/
├── active.json                   ← current selection
├── active-output-style.md        ← composed output-style artifact
├── focus.txt                     ← optional, set by user for focus-topic module
└── backups/<timestamp>/          ← automatic before every apply
```

## Data contracts

### Statusline payload (stdin to `compose-statusline.sh`)

Claude Code pipes a JSON object to the statusline command. Relevant fields we rely on:

- `workspace.current_dir`, `cwd` — working directory
- `transcript_path` — path to the session transcript file
- `cost.total_cost_usd`, `cost.total_duration_ms`
- `exceeds_200k_tokens` — heuristic "approaching limit" flag

Each module receives a path to the payload as its `$1` argument. Missing or empty fields must not crash the module — it should print nothing and exit 0.

### Module frontmatter (statusline `.sh`)

Shell comment header, grep-friendly:

```
# @module-id: <kebab-id>
# @name: Human Readable Name
# @description: One-line purpose.
# @deps: jq, git, ...
# @slot: flexible | left | right
# @default-priority: <number>
```

### Module frontmatter (output-style `.md`)

Standard YAML frontmatter:

```yaml
---
id: kebab-id
name: Human Readable Name
description: One-line purpose.
conflicts: [other-mode-id, ...]
priority: <number>
---
```

Body is pure markdown. `apply-style.sh` strips the frontmatter and concatenates bodies in ascending `priority` order to produce the composed artifact.

### Bundle schema

```json
{
  "id": "kebab-id",
  "name": "Display Name",
  "description": "One-line pitch.",
  "statusline": ["module-id", ...],
  "outputStyles": ["mode-id", ...]
}
```

## Activation flow

```
user types /style
  → command prompt in commands/style.md takes over
  → detects language from last user message
  → shows menu (bundles | mix | saved | custom | random)
user picks bundle "senior"
  → engine/apply-style.sh --bundle senior
      → validate modules exist
      → compose output-style markdown
      → back up ~/.claude/settings.json and mlk-style-kit/*
      → write active.json, active-output-style.md
      → patch settings.json to wire statusLine → compose-statusline.sh
  → user sees confirmation with paths
```

On every subsequent session, the statusLine command runs per-refresh, reads `active.json`, and composes live output.

## Isolation

During development, this repo is **self-contained**. The only time it writes outside its own directory is when a user explicitly applies a style:

- `~/.claude/mlk-style-kit/*` — plugin's own state dir
- `~/.claude/settings.json` — only `.statusLine` key is touched, always after backup

Project-scoped `.claude/` directories are never touched unless explicitly requested (future feature).

## Undo / safety

- Every apply creates a timestamped backup directory under `~/.claude/mlk-style-kit/backups/`.
- `apply-style.sh --undo` restores the most recent backup.
- `apply-style.sh --reset` removes the plugin's footprint from `settings.json` (after backing up).

## Language-adaptive UI

`commands/style.md` instructs the LLM to:
- Detect the user's conversation language from the most recent user message.
- Translate all menu labels and prompts into that language.
- Keep module IDs, file paths, and config keys in English (they are identifiers, not UI copy).

## Extending

Adding a module is a drop-in operation:

1. Create `modules/statusline/my-module.sh` (with executable bit and frontmatter) or `modules/output-styles/my-mode.md`.
2. Optionally add it to an existing or new bundle in `bundles/`.
3. No code changes needed elsewhere — `/style` discovers modules from disk.

## Open decisions (to revisit later)

- **Output-style activation.** Claude Code's native support for custom output styles may evolve; the composed `.md` file is written to a known path so the integration point can be updated without re-architecting modules.
- **Distribution channel.** Bitbucket vs GitHub vs internal mirror — chosen after MVP lands.
- **Telemetry.** Not included. Add opt-in anonymous usage counters later if the team wants visibility into which bundles/modules are popular.
