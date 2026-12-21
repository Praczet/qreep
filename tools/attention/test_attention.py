#!/usr/bin/env python3
"""Tests for scripts/qreep-attention. They use their own runtime directory, never the real one."""
from importlib.machinery import SourceFileLoader
from importlib.util import module_from_spec, spec_from_loader
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

sys.dont_write_bytecode = True
SCRIPT = Path(__file__).resolve().parents[2] / "scripts/qreep-attention_v0.0.1"
loader = SourceFileLoader("qreep_attention", str(SCRIPT))
attention = module_from_spec(spec_from_loader("qreep_attention", loader))
loader.exec_module(attention)


class AttentionTest(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.reports = Path(self.temporary.name) / "qreep/attention"
        self.reports.mkdir(parents=True)

    def call(self, *arguments):
        return subprocess.run([sys.executable, str(SCRIPT), *arguments], capture_output=True, text=True, timeout=20,
                              cwd=self.temporary.name, env={**os.environ, "XDG_RUNTIME_DIR": self.temporary.name})

    def found(self):
        return [json.loads(path.read_text()) for path in self.reports.iterdir()]

    def test_failure_reports_and_the_same_command_passing_clears(self):
        command = ["run", "--workspace", "5", "--", "test", "-e", "ready"]
        self.assertEqual(self.call(*command).returncode, 1)
        [report] = self.found()
        self.assertEqual((report["workspace"], report["level"], report["message"]), ("5", "error", "test failed (exit 1)"))
        self.assertNotIn("pid", report)
        (Path(self.temporary.name) / "ready").touch()
        self.assertEqual(self.call(*command).returncode, 0)
        self.assertEqual(self.found(), [])

    def test_exit_code_and_output_pass_through(self):
        done = self.call("run", "--workspace", "5", "--", "sh", "-c", "echo out; exit 7")
        self.assertEqual((done.returncode, done.stdout), (7, "out\n"))

    def test_stopping_it_yourself_is_not_a_failure(self):
        done = self.call("run", "--workspace", "5", "--", "sh", "-c", "kill -TERM $$")
        self.assertEqual((done.returncode, self.found()), (143, []))

    def test_missing_program(self):
        self.assertEqual(self.call("run", "--workspace", "5", "--", "no-such-program").returncode, 127)
        self.assertEqual(self.found()[0]["message"], "no-such-program failed (exit 127)")

    def test_set_list_clear(self):
        self.assertEqual(self.call("set", "--name", "Types", "--workspace", "vite", "--warning", "3 errors").returncode, 0)
        self.assertIn("types\twarning\tvite", self.call("list").stdout)
        self.assertEqual(self.call("clear", "types").returncode, 0)
        self.assertEqual(self.call("clear", "types").returncode, 1)

    def test_no_qreep_still_runs_the_command(self):
        self.reports.rmdir()
        done = self.call("run", "--workspace", "5", "--", "false")
        self.assertEqual(done.returncode, 1)
        self.assertIn("Qreep is not running", done.stderr)

    def test_options_never_reach_the_report(self):
        self.assertEqual(attention.plain_words(["/usr/bin/npm", "run", "test", "x"]), "npm run test")
        self.assertEqual(attention.plain_words(["mysql", "--password=x", "db"]), "mysql")
        self.assertEqual(attention.plain_words(["env", "TOKEN=x", "make"]), "env")

    def test_workspace_of_a_terminal_with_many_windows(self):
        clients = [{"pid": 9, "address": "0x1", "workspace": {"name": "1"}}, {"pid": 9, "address": "0x2", "workspace": {"name": "2"}}]
        self.assertEqual(attention.own_workspace(clients, {"address": "0x2"}, [40, 9]), "2")
        self.assertEqual(attention.own_workspace(clients, {"address": "0x7"}, [40, 9]), "1")
        self.assertEqual(attention.own_workspace(clients, None, [40]), "")


if __name__ == "__main__":
    unittest.main()
