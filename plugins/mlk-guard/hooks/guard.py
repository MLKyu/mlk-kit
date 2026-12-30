#!/usr/bin/env python3
"""mlk-guard: enforce project limits on what Claude Code may change.

Reads `mlk-guard.json` from the project root. No file, no effect.

  {"protected": ["*.lock", "src/generated/**"], "maxFiles": 10, "maxLines": 400}

File tools are checked before they run and denied. A shell command cannot be
judged reliably from its text, so protected files are hashed before it runs and
compared afterwards: that detects a change, it does not prevent it.

Limits count what Claude changed with file tools in this session since the last
commit, so work the user already had in progress is not held against Claude.
"""
import difflib
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile

CONFIG = "mlk-guard.json"
FILE_TOOLS = {"Edit", "MultiEdit", "Write", "NotebookEdit"}


class ConfigError(Exception):
    pass


def load_config(root):
    path = os.path.join(root, CONFIG)
    if not os.path.lexists(path):
        return None
    try:
        with open(path, encoding="utf-8") as f:
            cfg = json.load(f)
    except (OSError, ValueError) as e:
        raise ConfigError("%s cannot be read: %s" % (CONFIG, e))
    if not isinstance(cfg, dict):
        raise ConfigError("%s must be a JSON object" % CONFIG)
    unknown = set(cfg) - {"protected", "maxFiles", "maxLines"}
    if unknown:
        raise ConfigError("%s has unknown keys: %s" % (CONFIG, ", ".join(sorted(unknown))))
    protected = cfg.get("protected", [])
    if not isinstance(protected, list) or not all(isinstance(p, str) and p for p in protected):
        raise ConfigError('"protected" must be a list of patterns')
    for key in ("maxFiles", "maxLines"):
        v = cfg.get(key)
        if v is not None and (isinstance(v, bool) or not isinstance(v, int) or v < 1):
            raise ConfigError('"%s" must be a positive whole number' % key)
    return cfg


def compile_pattern(pattern):
    """Gitignore-like: no slash matches at any depth, a match covers everything under it."""
    p = pattern.rstrip("/")
    anchored = "/" in p
    p = p.lstrip("/")
    out, i = "", 0
    while i < len(p):
        if p.startswith("**/", i):
            out, i = out + "(?:.*/)?", i + 3
        elif p.startswith("**", i):
            out, i = out + ".*", i + 2
        elif p[i] == "*":
            out, i = out + "[^/]*", i + 1
        elif p[i] == "?":
            out, i = out + "[^/]", i + 1
        else:
            out, i = out + re.escape(p[i]), i + 1
    # Case-insensitive because macOS and Windows file systems usually are.
    return re.compile(("" if anchored else "(?:.*/)?") + out + "(?:/.*)?", re.I | re.S)


def matching_rule(rel, cfg):
    for pattern in [CONFIG] + cfg.get("protected", []):
        if compile_pattern(pattern).fullmatch(rel):
            return pattern
    return None


def relative(path, root):
    rel = os.path.relpath(path, root).replace(os.sep, "/")
    return None if rel == ".." or rel.startswith("../") else rel


def candidates(path, root):
    """The path as written and with symlinks resolved, both relative to the project."""
    found = [relative(os.path.normpath(path), root), relative(os.path.realpath(path), os.path.realpath(root))]
    return [r for r in dict.fromkeys(found) if r]


def read_text(path):
    try:
        with open(path, encoding="utf-8", errors="replace", newline="") as f:
            return f.read()
    except OSError:
        return ""


def changed_lines(old, new):
    matcher = difflib.SequenceMatcher(None, old.splitlines(), new.splitlines(), autojunk=False)
    return sum((a2 - a1) + (b2 - b1) for tag, a1, a2, b1, b2 in matcher.get_opcodes() if tag != "equal")


def after_edit(tool, args, current):
    if tool == "Write":
        return args.get("content", "")
    if tool == "NotebookEdit":
        return current + "\n" + args.get("new_source", "")  # close enough for a limit
    for e in args.get("edits") or [args]:
        old, new = e.get("old_string", ""), e.get("new_string", "")
        current = current.replace(old, new, -1 if e.get("replace_all") else 1) if old else new + current
    return current


def state_dir(event):
    base = os.path.join(tempfile.gettempdir(), "mlk-guard-%d" % os.getuid())
    folder = os.path.join(base, hashlib.sha256(str(event.get("session_id")).encode()).hexdigest()[:32])
    os.makedirs(folder, mode=0o700, exist_ok=True)
    return folder


def current_commit(root):
    r = subprocess.run(["git", "-C", root, "rev-parse", "HEAD"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    return r.stdout.decode().strip() if r.returncode == 0 else ""


def check_limits(event, tool, args, path, root, cfg):
    """Compare every file Claude touched with how it looked before the first touch."""
    ledger = os.path.join(state_dir(event), "ledger.json")
    commit = current_commit(root)
    try:
        with open(ledger) as f:
            saved = json.load(f)
    except FileNotFoundError:
        saved = {}
    originals = saved.get("originals", {}) if saved.get("commit") == commit else {}
    path = os.path.realpath(path)
    current = read_text(path)
    before = {p: changed_lines(text, read_text(p)) for p, text in originals.items()}
    after = dict(before)
    after[path] = changed_lines(originals.get(path, current), after_edit(tool, args, current))
    files, lines = sum(1 for n in after.values() if n), sum(after.values())
    if lines > sum(before.values()):  # shrinking a change is always allowed
        limit = None
        if cfg.get("maxFiles") and files > cfg["maxFiles"]:
            limit = "%d files changed (limit %d)" % (files, cfg["maxFiles"])
        elif cfg.get("maxLines") and lines > cfg["maxLines"]:
            limit = "%d lines changed (limit %d)" % (lines, cfg["maxLines"])
        if limit:
            return ("mlk-guard: this edit would bring your uncommitted work to %s. Do not work around this with "
                    "another tool. Stop, summarise what is done and what is left, and let the user review and "
                    "commit first." % limit)
    originals.setdefault(path, current)
    with open(ledger, "w") as f:
        json.dump({"commit": commit, "originals": originals}, f)
    return None


def check_file_tool(event, root, cwd, cfg):
    tool, args = event["tool_name"], event.get("tool_input") or {}
    path = args.get("file_path") or args.get("notebook_path")
    if not path:
        return None
    path = os.path.join(cwd, os.path.expanduser(path))
    names = candidates(path, root)
    for rel in names:
        rule = matching_rule(rel, cfg)
        if rule:
            return ("mlk-guard: %s is protected by \"%s\" in %s. Do not work around this with another tool. "
                    "Solve the task without changing this file, or stop and tell the user why it has to change."
                    % (rel, rule, CONFIG))
    if names and (cfg.get("maxFiles") or cfg.get("maxLines")):
        return check_limits(event, tool, args, path, root, cfg)
    return None


def snapshot(root, cfg):
    """Hash every protected file, including git-ignored ones such as .env."""
    found = {}
    for folder, dirs, files in os.walk(root):
        dirs[:] = [d for d in dirs if d not in (".git", "node_modules")]
        for name in files:
            path = os.path.join(folder, name)
            rel = relative(path, root)
            if rel and matching_rule(rel, cfg):
                try:
                    with open(path, "rb") as f:
                        found[rel] = hashlib.sha256(f.read()).hexdigest()
                except OSError:
                    found[rel] = "unreadable"
    return found


def snapshot_path(event):
    return os.path.join(state_dir(event), hashlib.sha256(str(event.get("tool_use_id")).encode()).hexdigest())


def after_shell(event, root, cfg):
    path = snapshot_path(event)
    if not os.path.exists(path):
        return None
    with open(path) as f:
        old = json.load(f)
    os.unlink(path)
    new = snapshot(root, cfg)
    touched = sorted(n for n in set(old) | set(new) if old.get(n) != new.get(n))
    if touched:
        return ("mlk-guard: that command changed protected files: %s. Stop, tell the user exactly what changed, "
                "and ask how to proceed." % ", ".join(touched[:10]))
    return None


def main():
    event = json.load(sys.stdin)
    name = event.get("hook_event_name")
    if name == "SessionEnd":
        shutil.rmtree(state_dir(event), ignore_errors=True)
        return
    cwd = event.get("cwd") or os.getcwd()
    root = os.environ.get("CLAUDE_PROJECT_DIR") or cwd
    problem = None
    try:
        cfg = load_config(root)
        if cfg is None:
            return
        if name != "PreToolUse":
            problem = after_shell(event, root, cfg)
        elif event.get("tool_name") in FILE_TOOLS:
            problem = check_file_tool(event, root, cwd, cfg)
        else:
            with open(snapshot_path(event), "w") as f:
                json.dump(snapshot(root, cfg), f)
    except ConfigError as e:
        problem = "mlk-guard: %s. Ask the user to fix it." % e
    if not problem:
        return
    out = {"hookEventName": name}
    if name == "PreToolUse":
        out.update(permissionDecision="deny", permissionDecisionReason=problem)
    else:
        out.update(additionalContext=problem)
    print(json.dumps({"hookSpecificOutput": out}))


if __name__ == "__main__":
    try:
        main()
    except Exception as e:  # A guard that crashes must not quietly let the edit through.
        print("mlk-guard failed: %r" % e, file=sys.stderr)
        sys.exit(2)
