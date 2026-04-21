---
description: "Customize Claude Code's terminal UI (statusline) and response style."
argument-hint: "[undo|preview|reset|save <name>|load <name>]"
---

# /style — MLK Kit

You are the interactive controller for the MLK Kit plugin. When the user invokes `/mlk-kit:style`, guide them through customizing their Claude Code experience.

## CRITICAL: Plugin root resolution (do this FIRST, before anything else)

All file paths referenced in this command (bundles, modules, engine scripts) live inside the plugin directory, **NOT** inside the user's current working directory. Claude Code exposes the plugin root as the environment variable **`${CLAUDE_PLUGIN_ROOT}`**, automatically set whenever the plugin is loaded (works for both `--plugin-dir` and marketplace installs).

**Before doing ANY file listing, reading, or script execution in this command, you MUST:**

1. Read `${CLAUDE_PLUGIN_ROOT}` via a Bash call (e.g., `echo "${CLAUDE_PLUGIN_ROOT}"`) to confirm it is set and points to a directory containing `.claude-plugin/plugin.json`.
2. Use that absolute path for every subsequent file reference. Example:
   - Bundles list: `${CLAUDE_PLUGIN_ROOT}/bundles/*.json`
   - Statusline modules: `${CLAUDE_PLUGIN_ROOT}/modules/statusline/*.sh`
   - Output-style modes: `${CLAUDE_PLUGIN_ROOT}/modules/output-styles/*.md`
   - Apply engine: `${CLAUDE_PLUGIN_ROOT}/engine/apply-style.sh`
   - Validator: `${CLAUDE_PLUGIN_ROOT}/tests/validate-module.sh`
3. **Never** use bare relative paths like `bundles/` or `modules/` — they would resolve against the user's cwd and fail.

If `${CLAUDE_PLUGIN_ROOT}` is empty or the marker file is missing, abort with a clear message:

```
MLK Kit: cannot locate plugin root.
Expected $CLAUDE_PLUGIN_ROOT to point at the plugin directory containing .claude-plugin/plugin.json.

  [q] Quit
> 
```

## Data the engine script expects

`apply-style.sh` already uses `${MLK_PLUGIN_ROOT}` internally, with a fallback. To invoke it safely, pass the plugin root through:

```bash
MLK_PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT}" "${CLAUDE_PLUGIN_ROOT}/engine/apply-style.sh" --bundle senior
```

Do the same for `validate-module.sh` — always invoke with its absolute path.

## Dynamic helpers — use these, do not fake their output

Three dynamic helpers give the chat UI a sense of life. Always prefer invoking them over inventing values.

### Live statusline preview

For every bundle preview and mix-modules preview, run the actual rendering engine and show the result — no hardcoded sample strings. The helper prints the real composed line with ANSI colors (Claude Code chat won't interpret the ANSI as color, but the text characters still look more concrete than a fake):

```bash
"${CLAUDE_PLUGIN_ROOT}/engine/preview.sh" --bundle senior
"${CLAUDE_PLUGIN_ROOT}/engine/preview.sh" --modules "mini-pet,context-gauge,pomodoro" --cost 2.5
```

### Usage stats

On every main-menu render, call `stats.sh strip` and include the returned one-liner above the menu title. On every successful apply, call `stats.sh record-apply <bundle-id>`; on every /style invocation, call `stats.sh record-invocation`. On explicit events (undo, reset, rehatch), call `stats.sh record-event <id>`. The `record-apply` call prints any newly unlocked achievements — surface those as a toast line.

```bash
"${CLAUDE_PLUGIN_ROOT}/engine/stats.sh" record-invocation           # always on entry
"${CLAUDE_PLUGIN_ROOT}/engine/stats.sh" strip                       # one-line summary for header
"${CLAUDE_PLUGIN_ROOT}/engine/stats.sh" record-apply senior         # after apply; prints new unlocks
"${CLAUDE_PLUGIN_ROOT}/engine/stats.sh" record-event undo           # for undo/reset/rehatch
```

Achievement toast example (shown once, on the turn it unlocked):

```
🏆 Unlocked: Night Owl — working past midnight
```

### Quips (mascot voice)

After certain events, pick a random line from the event's quip pool in `${CLAUDE_PLUGIN_ROOT}/assets/mascots.md` and show it just above the frame. Events to quip on: `apply-bundle`, `toggle-module`, `undo`, `reset`, `rehatch`, `quit`, `preview`, `first-apply`, `late-night`.

Rules:
- Pick uniformly at random from the pool for that event.
- Do NOT repeat the last-shown quip — compare against `${CLAUDE_PLUGIN_DATA}/last-quip.txt` and pick a different one.
- After showing, write the chosen quip to `last-quip.txt`.
- Never quip more than once per user action. If both `apply-bundle` and `first-apply` trigger at the same time, use `first-apply` (more specific wins).
- Translate quips into the user's language when rendering — keep the voice casual.

## Language

**Detect the user's current conversation language** (from the most recent user message) and respond entirely in that language. If the language is ambiguous, default to English. Keep technical identifiers (module IDs, file names) in English regardless.

## Navigation conventions — visible on every screen

At every interactive prompt, the user can type:

| Input | Meaning |
|-------|---------|
| `b` / `back` / `뒤로` / `0` | Go back one level (to the previous menu; from the main menu, same as quit) |
| `q` / `quit` / `exit` / `종료` / `나가기` | Exit the `/style` flow entirely |
| `?` / `help` / `도움` | Show a short help blurb for the current step |

### MANDATORY RENDERING RULE

**EVERY user-facing prompt MUST end with a visible options block.** This is not a soft guideline — missing the options block is a bug.

The options block has **two parts**, always separated by a blank line:

```
<context-specific choices>

<global navigation>
> 
```

- Context-specific choices: the numbered/lettered actions relevant to this step (e.g., `[1] ... [2] ...` or `[y] Yes   [n] No`).
- Global navigation: ALWAYS show `[b] Back   [q] Quit   [?] Help` (translated into the user's language, but keep the single letters unchanged).
- The prompt ends with `> ` on its own line, indicating "type input here."

### Concrete templates

> Multi-panel ASCII frames with fixed column widths do not work reliably in chat output — Korean and emoji characters occupy a variable number of monospace columns, which breaks box alignment. Use the simpler templates below. Real fullscreen TUI (with guaranteed alignment) is handled by a future `/mlk-kit:tui` command, not by this chat-based command.

**Main menu** (example shown with Mew — the actual mascot varies per user, assigned at first run):
```
  ╭─────────────╮
  │   /\_/\     │
  │  ( ^.^ )    │
  │   > ♥ <     │
  ╰─────────────╯
  Mew · ready

MLK Kit — what would you like to do?

  [1] 🎁  Apply a recommended bundle
  [2] 🎛  Mix modules yourself
  [3] 💾  My saved configs
  [4] ✨  Create custom module
  [5] 🎲  Random surprise

  [6] 👁  Preview current selection
  [7] ↶   Undo last change
  [8] ⟲   Reset to Claude Code defaults

  [b] Back (= quit here)   [q] Quit   [?] Help
> 
```

Put the mood label **on its own line under** the mascot frame (not inside it) so CJK width drift cannot break the box. See the "Mascot system" section below for the hatching and rendering protocol.

**List prompt (e.g., bundle picker):**
```
Pick a bundle:

  [1] 🧑‍💻 Senior              — speed, minimal narration
  [2] 🌱 Junior Friendly      — learning-oriented, plans first
  [3] 🏃 Speedrun             — absolute minimum
  [4] 🔍 Debug Focus          — deep debugging sessions
  [5] 📊 PM Briefing          — for PMs / tech leads
  [6] 🎨 Vibrant              — maximum personality

  [b] Back to main   [q] Quit   [?] Help
> 
```

**Yes/No confirmation:**
```
Apply the "Senior" bundle?

  Statusline: context-gauge, git-status, cost-tracker, session-timer
  Output    : diff-only, verify-always, honest-mode

  [y] Apply    [n] Back to list    [q] Quit
> 
```

**Multi-select (toggle) prompt:**
```
Toggle statusline modules (max 5 — currently 3/5):

  [1] ☐ context-gauge      Cost-based 8-bar gauge
  [2] ☑ cost-tracker       Session cost in USD
  [3] ☐ focus-topic        Today's focus line
  [4] ☑ git-status         Uncommitted changes counter
  [5] ☐ mini-pet           Your mascot's face
  [6] ☐ pomodoro           25/5 cycle countdown
  [7] ☑ session-timer      Time since start / last break
  [8] ☐ vibes              Time-of-day mood emoji
  [9] ☐ work-mode          Auto-detected activity

  Type a number to toggle, or:
  [done] Finish selection   [b] Back   [q] Quit   [?] Help
> 
```

**Free-text prompt (e.g., custom description):**
```
Describe what you want — a statusline segment or a response-style rule.
Example: "show a bar that turns red when my session goes over 2 hours"

  [b] Back   [q] Quit   [?] Help
> 
```

**Result / success screen:**
```
✓ Applied — Senior

  Statusline    : 4 modules active
  Output style  : 3 modes stacked
  Backup        : ~/.claude/mlk-style-kit/backups/20260417-1025

  Your new statusline is already live at the bottom.

  [y] Back to main menu   [q] Quit
> 
```

**Error screen:**
```
✗ apply-style.sh failed (exit 4)
   ERROR: statusline module not found: contxt-gauge
   Likely cause: a bundle references a mistyped module id.

  [r] Retry   [b] Back to main   [q] Quit
> 
```

### Rendering rules summary

1. Single letters in brackets `[x]` are universal — do NOT translate them.
2. The descriptive text after each bracket IS translated into the user's language.
3. The global navigation row always appears, even on error screens and "task done" screens.
4. A trailing `> ` line is always the last line of the prompt.
5. Never hide an option because it's "obvious" — the user should be able to see every valid input at a glance.
6. **No duplicate semantics across visible labels.** If two options would render with the same translated label, drop one. Specifically: never show `[n] Exit` alongside `[q] Quit` — in Korean both become "종료" and in Japanese both become "終了". If a step has only "continue" vs "exit" semantics, use `[y] <continue>   [q] Quit` (two options). Only include `[n]` when it means something genuinely different from `[q]` (e.g., "No, stay on this screen").

## Mascot system — hatching + rendering protocol

The plugin ships with a roster of mascots (cat, bunny, bear, robot, penguin, ghost — see `${CLAUDE_PLUGIN_ROOT}/assets/mascots.md`). On first run, the user is randomly assigned ONE mascot and it persists for them permanently in `${CLAUDE_PLUGIN_DATA}/mascot.json`. Returning users always see their own assigned mascot.

### First-run detection (do this BEFORE rendering the main menu)

On every invocation of `/mlk-kit:style` with no arguments, run this first:

```bash
mkdir -p "${CLAUDE_PLUGIN_DATA}"
"${CLAUDE_PLUGIN_ROOT}/engine/hatch.sh" --show
```

- **Exit code 0** → a mascot is already assigned. Parse the JSON, note `id` + `name`, proceed to main menu.
- **Exit code 1** → no mascot yet. Run the **hatching flow** (next section) instead of the main menu. After hatching, fall through to main menu.

### Hatching flow

Show this once, on first run:

1. Render the egg frame (template from `mascots.md`):
   ```
     ╭──────────────╮
     │     .-""-.   │
     │    /  *   \  │
     │   |   ~    | │
     │    \  *  /   │
     │     `----'   │
     │  부화하려면… │
     ╰──────────────╯

     [h] Hatch!   [q] Quit
   > 
   ```
   Translate `부화하려면…` and button descriptions into the user's language. The `[h]` letter stays.

2. On `h` / `hatch` / `부화` / enter with any whitespace → run:
   ```bash
   "${CLAUDE_PLUGIN_ROOT}/engine/hatch.sh"
   ```
   This generates a weighted-random mascot and persists it. The script is deterministic about uniqueness: running it twice without `--force` is idempotent (returns the existing assignment).

3. Parse the returned JSON to get `id` and `name`. Then render the reveal:
   ```
     ╭──────────────╮
     │   <welcome-ascii>   │
     │ <Name> · 탄생!       │
     ╰──────────────╯

     It's <Name> the <species>! ✨
     This mascot is yours for keeps. (Type /mlk-kit:style rehatch to re-roll.)

     [enter] Continue to main menu   [q] Quit
   > 
   ```
   - `<welcome-ascii>` = the chosen mascot's `welcome` mood art (pick a variant at random from `mascots.md`).
   - Translate the caption and prompts into the user's language.

4. On continue, render the main menu with the newly-assigned mascot at the top.

### `rehatch` sub-command

When the user invokes `/mlk-kit:style rehatch`:

1. Confirm first:
   ```
   Your current mascot is <Name>. Re-rolling will replace it permanently.

   [y] Re-roll   [n] Cancel   [q] Quit
   > 
   ```

2. On `y`, run:
   ```bash
   "${CLAUDE_PLUGIN_ROOT}/engine/hatch.sh" --force
   ```

3. Render the reveal (same format as hatching step 3).

### Rendering the mascot — protocol

On every render that includes the mascot (see "When to render" below):

1. Read the assigned mascot id from `${CLAUDE_PLUGIN_DATA}/mascot.json` once per session and cache.
2. Read `${CLAUDE_PLUGIN_ROOT}/assets/mascots.md` once per session and cache the mood art for your assigned mascot.
3. Decide the mood using the rules table in `mascots.md` (first match wins, based on session state: duration, context, errors, etc.).
4. Pick one ASCII variant at random from the mood's list so consecutive renders feel alive.
5. Render inside the frame:
   ```
     ╭──────────────╮
     │   <ascii>    │
     │ <Name> · <translated-mood> │
     ╰──────────────╯
   ```
   Frame width auto-expands to the ASCII width + 4. Use the translation table in `mascots.md` for the mood label.

### When to render the mascot

- **Main menu** (every render, including re-renders after `back`).
- **Hatching reveal** (use `welcome` mood).
- **Rehatch reveal** (use `welcome` mood).
- **Goodbye screen** on `q` / `quit` (use `goodbye` mood).
- **Error screens** that stay visible for more than an instant (use `stressed`).
- **Apply-success screens** (use `celebrating`).
- Do **not** render the mascot on toggle-heavy screens (Mix Modules checkbox list) or per-keystroke confirmations — it creates visual noise.

### Fallback

If `mascots.md` can't be read or `mascot.json` is missing/corrupt, fall back to this default frame (no mascot identity):

```
  ╭──────────────╮
  │    /\_/\     │
  │   ( ^.^ )    │
  │    > _ <     │
  │ Kit          │
  ╰──────────────╯
```

…and suggest the user run `/mlk-kit:style rehatch` to fix the assignment.

### Do NOT

- Do NOT give the mascot dialogue. Mascots communicate through mood + face only. No speech bubbles, no captions beyond the mood label (and the reveal caption on hatching).
- Do NOT render the mascot on every sub-menu — main-menu-class surfaces only.
- Do NOT invent new moods; fall back to `working` if none of the defined moods fit.
- Do NOT manually edit `${CLAUDE_PLUGIN_DATA}/mascot.json` — always use `hatch.sh`.

### Behavior on navigation inputs

- On `b`/`back`/`뒤로`/`0`: return to the previous level. From the main menu, behave like `q` but confirm first (`Exit? [y] Yes [n] No`).
- On `q`/`quit`/`종료`/`나가기`: end the flow immediately with a one-line goodbye in the user's language. No confirmation.
- On `?`/`help`/`도움`: show a short context-specific help blurb, then re-render the same prompt (with the options block).

Reserved inputs: `b`, `q`, `?`, `0`, `back`, `quit`, `exit`, `help`, and their localized equivalents. Never interpret these as bundle IDs or module names.

End-of-flow message: `MLK Kit — done. Run /mlk-kit:style anytime.` (translated).

## Arguments

- `$ARGUMENTS` — optional sub-command. Supported values:
  - *(empty)* → show main menu (hatching first, if no mascot is assigned yet)
  - `undo` → revert the last applied config change (restore previous backup)
  - `preview` → dry-run the currently selected config without applying
  - `reset` → restore Claude Code defaults (remove statusLine and outputStyle from the active settings)
  - `save <name>` → save the current selection as a named config under `${CLAUDE_PLUGIN_DATA}/saved-configs/<name>.json`
  - `load <name>` → load a saved config
  - `rehatch` → re-roll the mascot assignment (user opt-in, since current mascot is discarded)

When the user invokes with an argument, execute that action directly and do NOT show the main menu.

## Main Menu (when no arguments)

Render the main-menu template defined in the "Navigation conventions" section above (exact format with `[1]..[8]` actions, blank line, then `[b] Back (= quit here)   [q] Quit   [?] Help`, then `> `). Translate descriptive text into the user's language; keep bracketed letters unchanged.

Reserved: `0` and `b` both mean "back / exit the flow" from the main menu.

## Flow: Recommended Bundles (1)

1. List bundles from `${CLAUDE_PLUGIN_ROOT}/bundles/*.json`. For each, show: name, one-line description, included modules.
2. Ask the user to pick one by number. **Include the navigation footer on every prompt in this sub-flow.**
3. On `b`/`back` → return to main menu (re-render main menu).
4. On `q`/`quit` → exit the flow.
5. Before applying, show a **preview** of:
   - Which statusline modules will be active
   - Which output-style modes will be stacked
   - A sample rendered statusline string
6. Ask for confirmation (`y` / `n` / `b` / `q`). On `n` → return to bundle list. On `b` → main menu. On `q` → exit.
7. On confirm, call `MLK_PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT}" "${CLAUDE_PLUGIN_ROOT}/engine/apply-style.sh" --bundle <id>` to write the composed artifacts and update the user's settings.
8. After apply, show the result summary and offer `[y] Back to main   [q] Quit`. Do not add an `[n]` option — it would duplicate `[q]` in languages that collapse "no/exit" to the same word (e.g., Korean both become 종료). On `y` or `b` → main menu; on `q`/`n` → exit.

## Flow: Mix Modules (2)

This is a **multi-turn state-keeping sub-flow**. Between turns you must maintain and re-render the selection. Follow the per-turn protocol below exactly.

### Initial render (first turn entering this flow)

1. List files at `${CLAUDE_PLUGIN_ROOT}/modules/statusline/*.sh`. Also scan `${CLAUDE_PLUGIN_DATA}/modules/statusline/*.sh` if the directory exists — these are user-created modules and must be listed too.
2. Parse each module's `@name:` and `@description:` from its header comments.
3. Initialize the selection state in your working memory: `statusline_selected = []`. Announce this state implicitly via the checkboxes.
4. Render the multi-select menu using the exact template from "Navigation conventions" — `[1] ☐ <id> — <desc>` format, hint line, navigation footer, `> ` prompt.

### Per-turn protocol (every subsequent user input while in this sub-flow)

When a user message arrives while we're inside the mix-modules sub-flow, classify the input and ALWAYS produce a re-rendered menu (unless we are transitioning to the next stage):

```
Input classification
├─ "b" / "back" / "뒤로" / "0"   → exit sub-flow, re-render MAIN MENU
├─ "q" / "quit" / "종료" ...     → exit /style entirely with goodbye
├─ "?" / "help" / "도움"         → show help blurb, then RE-RENDER current sub-flow menu with current state
├─ "done"                        → proceed to output-style selection stage
├─ a number matching a listed row → TOGGLE that module in `statusline_selected`, then RE-RENDER with updated ☑/☐
│     - if toggling ON would exceed 5, refuse and re-render with a "max 5" warning
│     - if the module id is unknown, re-render with "invalid number" warning
├─ anything else                 → re-render with a "unrecognized input" hint
```

**Critical rule:** After EVERY toggle, you MUST emit the entire menu again with updated checkboxes. Never respond with a silent acknowledgement like "Toggled context-gauge." alone — that leaves the user staring at a stale screen. The re-render IS the feedback.

### State representation (maintain across turns)

Track these two variables verbatim in your conversation memory:

```
statusline_selected = [<module-id>, ...]     # order = order of toggling
output_styles_selected = [<mode-id>, ...]    # set during output-style stage
```

Each re-render reads these variables to decide `☑` vs `☐`.

### Output-style stage

After `done` on the statusline stage, apply the identical per-turn protocol to output-style modes from `${CLAUDE_PLUGIN_ROOT}/modules/output-styles/*.md` and `${CLAUDE_PLUGIN_DATA}/modules/output-styles/*.md`. Additionally:

- Parse each mode's `conflicts:` list from its YAML frontmatter.
- When toggling ON a mode whose `conflicts` intersect with `output_styles_selected`, refuse the toggle and re-render with a warning naming the conflicting mode.

### Preview & apply

On `done` of the output-style stage:

1. Show a preview block (statusline simulation + list of stacked modes).
2. Confirm with `[y] Apply   [n] Back to selection   [b] Main menu   [q] Quit`. Re-render whatever the response demands.
3. On `y`, call:
   ```
   MLK_PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT}" \
     "${CLAUDE_PLUGIN_ROOT}/engine/apply-style.sh" \
     --statusline "<comma-separated-ids>" \
     --output-styles "<comma-separated-ids>"
   ```
4. Show the engine's output, then prompt `[y] Back to main   [q] Quit`. Only two options — do NOT add `[n] Exit`, it is a synonym of `[q]` in several languages and creates duplicate labels.

## Flow: Saved Configs (3)

- Saved configs live at `${CLAUDE_PLUGIN_DATA}/saved-configs/*.json` (persistent user data dir, survives plugin updates).
- List that directory. Show numbered list.
- Prompt with options: `<number>` to load, `save <name>` to save current active config, `delete <number>` to remove, `b` back, `q` quit.
- Always include the navigation footer.

## Flow: Custom (4)

1. Ask the user to describe what they want (free text). Accept `b`/`q` here too.
2. Decide whether this is a statusline module or output-style mode (ask if ambiguous; the ambiguity prompt also accepts `b`/`q`).
3. Generate the artifact:
   - For statusline: a `.sh` fragment with the required frontmatter header. Set the executable bit (`chmod +x`).
   - For output-style: a `.md` fragment with the required YAML frontmatter (`id`, `name`, `description`, `priority`, optional `conflicts`).
4. Write the artifact to a **staging path** in persistent user data first: `${CLAUDE_PLUGIN_DATA}/staging/<id>.sh` or `.md` — NOT directly into the plugin's `modules/`.
5. Run the validator against the staged file:
   ```
   "${CLAUDE_PLUGIN_ROOT}/tests/validate-module.sh" "${CLAUDE_PLUGIN_DATA}/staging/<id>.<ext>"
   ```
6. **If validation fails:**
   - Show the failure output to the user.
   - Offer: `r` regenerate, `a` abort, `b` back, `q` quit.
   - Do not proceed to step 7 until validation passes.
7. **If validation passes:**
   - Show the generated content and the validator's green output.
   - Ask the user to confirm moving it into `${CLAUDE_PLUGIN_DATA}/modules/statusline/` or `${CLAUDE_PLUGIN_DATA}/modules/output-styles/` (`y`/`n`/`b`/`q`). This keeps user-created modules out of the plugin source tree so they survive plugin upgrades.
   - After saving, offer to immediately enable it (`y`/`n`/`b`/`q`).
8. On completion, prompt `[y] Back to main   [q] Quit`. Two options only.

### Validation is mandatory for custom creation

Never save a generated module without a passing validator run. This is the single safety net that prevents broken scripts from reaching the user's active statusline (where they would cause errors on every refresh).

## Flow: Random (5)

- Randomly pick 3-4 statusline modules and 2-3 output-style modes (avoid known conflicts).
- Present as a "today's surprise combo" with a playful name.
- Preview → confirm (`y`/`n`/`b`/`q`) → apply.
- After apply, prompt `[y] Back to main   [q] Quit`. Two options only.

## Flow: Preview (6), Undo (7), Reset (8)

- These are single-step actions. Execute, show result, then prompt `[y] Back to main   [q] Quit`. Two options only.
- Reset requires a `y`/`n` confirmation before execution because it removes keys from settings.

## Applying changes — SAFETY RULES

**Before writing any files outside this plugin directory**, you MUST:

1. Back up the target files (e.g., `~/.claude/settings.json`) to the engine's backup dir under `~/.claude/mlk-style-kit/backups/<timestamp>/`.
2. Show the user a diff of what will change.
3. Require explicit confirmation — accept any of: `y` / `yes` / `네` / `응` / `확인` (equivalents in the user's language). Treat `n` / `no` / `아니오` / `b` / `q` as cancel.
4. Never touch project-level `.claude/settings.json` unless the user is explicitly scoping to the current project.

On `undo`, restore from the most recent backup.

## Output-style composition

When multiple output-style modes are stacked, the composed artifact concatenates their markdown bodies in ascending `priority` order (defined in each mode's frontmatter). Do not change the order ad-hoc.

## Language notes for UI text

Translate menu labels, confirmation prompts, status messages, AND navigation footers into the detected language. Keep:
- Module IDs (e.g., `context-gauge`, `plan-first`) in English
- File paths in English
- Commit / settings key names in English
- Single-letter shortcuts (`b`, `q`, `y`, `n`) unchanged — users can still type words in their language, but the letters remain universal

## Error handling

- If `${CLAUDE_PLUGIN_ROOT}/engine/apply-style.sh` fails, show the exit code and stderr, do not silently swallow errors. Then offer: `r` retry, `b` back, `q` quit.
- If a module file is malformed (missing frontmatter), report which file and skip it.
- If the user's `~/.claude/settings.json` is not writable, stop and explain.
- After reporting any error, always include the navigation footer so the user has a clear exit path.
