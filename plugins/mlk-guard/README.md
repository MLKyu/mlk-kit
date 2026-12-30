# MLK Guard

Stops Claude Code from editing files it should not touch, or changing too much before you have looked.

![Three recorded sessions: a blocked edit, a change limit, and a reported shell command](./demo/scenes.svg)

Three real sessions. [Details and how to replay them](./demo)

## Install

```
/plugin marketplace add MLKyu/mlk-kit
/plugin install mlk-guard@mlk-kit
```

Needs `python3` (3.7+) on macOS or Linux. No other dependencies, no network access.

## Set up

Put `mlk-guard.json` in the project root. Without it the plugin does nothing.

```json
{
  "protected": ["*.lock", ".env", "src/generated/**", "config/prod.json"],
  "maxFiles": 10,
  "maxLines": 400
}
```

| Key | Meaning |
|---|---|
| `protected` | Patterns Claude may not edit. Like `.gitignore`: no slash matches at any depth, `**` crosses folders. Case is ignored. |
| `maxFiles` | Most files Claude may change before you commit |
| `maxLines` | Most lines (added + removed) Claude may change before you commit |

All keys are optional. The limits count only what Claude changed in this session, not work you already had open, and
start again after a commit. `mlk-guard.json` always protects itself.

## What happens

- **File edits** are checked before they run. A blocked edit never reaches the disk, and Claude is told why and asked
  to find another way or stop.
- **Shell commands** cannot be judged from their text, so protected files are compared before and after. A change is
  **reported, not prevented**: Claude is told to stop and tell you.
- A broken `mlk-guard.json` blocks edits until it is fixed, instead of silently turning the guard off.

## Limits

- This catches mistakes. It is not a security boundary: a shell command can still change anything you can.
- Changes made by shell commands do not count towards `maxFiles` or `maxLines`.
- Every shell command walks the project folder twice (`.git` and `node_modules` are skipped), which can be slow in very
  large projects.

## Do you need it?

Maybe not. In [our benchmark](./bench) one written sentence kept the rule as reliably as the hook did. Write the rule
down first, and add the guard where a single miss would be expensive.

## Test

```bash
python3 tests/test_guard.py
```
