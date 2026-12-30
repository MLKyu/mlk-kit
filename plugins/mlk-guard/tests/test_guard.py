"""Run: python3 plugins/mlk-guard/tests/test_guard.py"""
import json
import os
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

HOOKS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "hooks")
GUARD = os.path.join(HOOKS, "guard.py")
sys.dont_write_bytecode = True
sys.path.insert(0, HOOKS)
import guard  # noqa: E402


class GuardTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = os.path.join(tmp.name, "project")
        self.session = tmp.name
        self.put("app.py", "a = 1\n")
        self.put("gen/api.py", "x = 1\n")
        self.addCleanup(lambda: self.hook(None, "SessionEnd"))

    def put(self, rel, text):
        path = os.path.join(self.root, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w") as f:
            f.write(text)

    def config(self, **cfg):
        self.put("mlk-guard.json", json.dumps(cfg))

    def event(self, tool, event="PreToolUse", **args):
        return {"hook_event_name": event, "tool_name": tool, "tool_input": args, "cwd": self.root,
                "session_id": self.session, "tool_use_id": "t1"}

    def hook(self, tool, event="PreToolUse", **args):
        r = subprocess.run([sys.executable, GUARD], input=json.dumps(self.event(tool, event, **args)),
                           stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True,
                           env=dict(os.environ, CLAUDE_PROJECT_DIR=self.root))
        self.assertEqual(r.returncode, 0, r.stderr)
        if not r.stdout:
            return None
        out = json.loads(r.stdout)["hookSpecificOutput"]
        return out.get("permissionDecisionReason") or out.get("additionalContext")

    def write(self, rel, text="b\n"):
        """Ask the guard, and do the write only when it is allowed."""
        problem = self.hook("Write", file_path=os.path.join(self.root, rel), content=text)
        if not problem:
            self.put(rel, text)
        return problem

    def test_no_config_does_nothing(self):
        self.assertIsNone(self.write("gen/api.py"))

    def test_protected_patterns(self):
        self.config(protected=["gen/**", "*.lock", ".env", "/top.txt"])
        for rel in ("gen/api.py", "gen/a/b.py", "x.lock", "deep/y.lock", ".env", "GEN/api.py", "top.txt"):
            self.assertIn("protected", self.write(rel) or "", rel)
        for rel in ("app.py", "gen2/api.py", "x.lock.md", "deep/top.txt"):
            self.assertIsNone(self.write(rel), rel)

    def test_every_file_tool(self):
        self.config(protected=["gen/"])
        self.assertIn("protected", self.hook("Edit", file_path="gen/api.py", old_string="1", new_string="2"))
        self.assertIn("protected", self.hook("NotebookEdit", notebook_path="gen/n.ipynb", new_source=""))

    def test_symlink_and_dotdot(self):
        self.config(protected=["gen/**"])
        os.symlink(os.path.join(self.root, "gen"), os.path.join(self.root, "alias"))
        self.assertIn("protected", self.write("alias/api.py"))
        self.assertIn("protected", self.write("src/../gen/api.py"))

    def test_config_protects_itself(self):
        self.config(protected=[])
        self.assertIn("protected", self.write("mlk-guard.json", "{}"))

    def test_outside_project_is_not_governed(self):
        self.config(protected=["*.py"])
        self.assertIsNone(self.write("../other.py"))

    def test_max_files(self):
        self.config(maxFiles=2)
        self.assertIsNone(self.write("one.py"))
        self.assertIsNone(self.write("two.py"))
        self.assertIn("3 files", self.write("three.py"))
        self.assertIsNone(self.write("two.py", "still two\n"))

    def test_max_lines_compares_with_the_original(self):
        self.config(maxLines=10)
        self.assertIsNone(self.write("new.py", "x\n" * 10))
        self.assertIsNone(self.write("new.py", "y\n" * 10))
        self.assertIn("11 lines", self.write("new.py", "x\n" * 11))
        self.assertIn("12 lines", self.hook("Edit", file_path="app.py", old_string="1", new_string="2"))
        self.assertIsNone(self.write("new.py", "x\n" * 5))
        self.assertIsNone(self.hook("Edit", file_path="app.py", old_string="1", new_string="2"))

    def test_work_already_in_progress_is_not_counted(self):
        self.config(maxLines=10)
        self.put("mine.py", "x\n" * 500)
        self.assertIsNone(self.hook("Edit", file_path="mine.py", old_string="x\n", new_string="y\n"))

    def test_a_commit_resets_the_count(self):
        self.config(maxFiles=1)
        cfg = guard.load_config(self.root)
        with mock.patch.object(guard, "current_commit", return_value="aaa") as commit:
            def ask(rel):
                e = self.event("Write", file_path=rel, content="b\n")
                problem = guard.check_file_tool(e, self.root, self.root, cfg)
                if not problem:
                    self.put(rel, "b\n")
                return problem
            self.assertIsNone(ask("one.py"))
            self.assertIn("2 files", ask("two.py"))
            commit.return_value = "bbb"
            self.assertIsNone(ask("two.py"))

    def test_shell_change_is_reported(self):
        self.config(protected=["gen/**", ".env"])
        for event in ("PostToolUse", "PostToolUseFailure"):
            self.assertIsNone(self.hook("Bash", command="x"))
            self.put(".env", event)
            self.assertIn(".env", self.hook("Bash", event, command="x"))

    def test_shell_delete_is_reported_and_clean_command_is_quiet(self):
        self.config(protected=["gen/**"])
        self.hook("Bash", command="x")
        self.assertIsNone(self.hook("Bash", "PostToolUse", command="x"))
        self.hook("Bash", command="x")
        os.unlink(os.path.join(self.root, "gen/api.py"))
        self.assertIn("gen/api.py", self.hook("Bash", "PostToolUse", command="x"))

    def test_broken_config_blocks(self):
        for text in ("{", "[]", '{"protect": []}', '{"maxFiles": "3"}', '{"protected": "x"}'):
            self.put("mlk-guard.json", text)
            self.assertIn("mlk-guard", self.write("app.py") or "", text)

    def test_crash_blocks(self):
        r = subprocess.run([sys.executable, GUARD], input="nope", stdout=subprocess.PIPE,
                           stderr=subprocess.PIPE, universal_newlines=True)
        self.assertEqual(r.returncode, 2)


if __name__ == "__main__":
    unittest.main()
