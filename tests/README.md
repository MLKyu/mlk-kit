# Tests

Two entry points:

## `validate-module.sh <file>`

Validates **one** file. Auto-detects type by extension + path:

- `modules/statusline/*.sh` — runs executable check, frontmatter headers, `bash -n` syntax, smoke-runs with empty and realistic payloads, enforces single-line output and max length.
- `modules/output-styles/*.md` — checks YAML frontmatter block, required fields (`id`, `name`, `description`, `priority`), `id` matches filename, body non-empty, `conflicts` references resolve.
- `bundles/*.json` — checks valid JSON, required keys, `id` matches filename, all referenced modules exist, no internally-conflicting output-styles stacked.

Called by:
- `/style` command when a user creates a custom module (before saving).
- `test-all.sh` (below) in a loop.

Exit code: `0` on pass, `1` on validation failure, `2` on usage error.

## `test-all.sh`

Runs `validate-module.sh` over every file in `modules/` and `bundles/`, then executes an end-to-end smoke test of the compose engine (apply a bundle into a throwaway `$HOME`, then run `compose-statusline.sh` with a fake payload).

Run manually:

```bash
./tests/test-all.sh
```

Exit code: `0` all green, `1` at least one failure.

Intended for:
- Pre-commit / pre-PR local check.
- CI pipeline when distribution is set up.

## Portability note

The validator uses a portable timeout wrapper — `timeout`, `gtimeout`, or a bash background-kill fallback — so it runs on stock macOS without coreutils.
