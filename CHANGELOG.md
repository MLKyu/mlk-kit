# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- `mlk-guard` 0.1.0, a separate plugin in the same marketplace: blocks edits to protected files and oversized changes, with a benchmark comparing written and enforced rules.

## [0.1.0] - 2026-04-20

### Added
- Initial release.
- 9 statusline modules: `context-gauge`, `cost-tracker`, `focus-topic`, `git-status`, `mini-pet`, `pomodoro`, `session-timer`, `vibes`, `work-mode`.
- 7 output-style modes: `clarify-first`, `diff-only`, `honest-mode`, `plan-first`, `session-recap`, `tradeoff-radar`, `verify-always`.
- 6 curated bundles: `senior`, `junior-friendly`, `speedrun`, `debug-focus`, `pm-briefing`, `vibrant`.
- Mascot roster (6 entries): `mew`, `mochi`, `kuma`, `bolt`, `pip`, `wisp`.
- `/mlk-kit:style` — interactive controller with language-adaptive UI, bundle picker, mix-modules flow, saved configs, custom module generation, and random surprise.
- `/mlk-kit:break` — session-timer reset command.
- Engine scripts: `apply-style.sh`, `compose-statusline.sh`, `preview.sh`, `stats.sh`, `hatch.sh`, `break.sh`.
- Validation + smoke-test harness under `tests/` (`validate-module.sh`, `test-all.sh`).
- Marketplace manifest (`.claude-plugin/marketplace.json`) for GitHub-based distribution.

[Unreleased]: https://github.com/MLKyu/mlk-kit/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/MLKyu/mlk-kit/releases/tag/v0.1.0
