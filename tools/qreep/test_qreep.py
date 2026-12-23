#!/usr/bin/env python3
"""Run with: python3 tools/qreep/test_qreep.py

A fake quickshell answers, so nothing reaches the real shell."""
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

QREEP = Path(__file__).resolve().parents[2] / "scripts/qreep_v0.0.1"
FAKE = """#!/bin/sh
[ -n "$DEAD" ] && exit 255
if [ "$4" = show ]; then cat <<'END'
target qreep-doctor
  function toggle(): void
  function later(id: string, time: string): string
target qreep-borg
  function togglePanel(): void
target qreep-focus
  function stop(): string
target osd
  function showMessage(message: string, durationMs: string): void
END
else shift 4; printf '%s|' "$@"; exit "${CODE:-0}"; fi
"""


class QreepTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.bin = Path(temp.name)
        (self.bin / "quickshell").write_text(FAKE)
        (self.bin / "quickshell").chmod(0o755)

    def qreep(self, *args, **env):
        path = f"{self.bin}:{os.environ['PATH']}"
        return subprocess.run([str(QREEP), *args], capture_output=True, text=True, env={**os.environ, "PATH": path, **env})

    def test_a_name_alone_opens_it(self):
        self.assertEqual(self.qreep("doctor").stdout, "qreep-doctor|toggle|")
        self.assertEqual(self.qreep("borg").stdout, "qreep-borg|togglePanel|")
        self.assertEqual(self.qreep("qreep-doctor").stdout, "qreep-doctor|toggle|")

    def test_a_name_with_nothing_to_open_runs_nothing(self):
        result = self.qreep("focus")
        self.assertEqual(result.returncode, 2)
        self.assertIn("qreep focus stop", result.stdout)
        self.assertNotIn("|", result.stdout)

    def test_arguments_arrive_whole_and_spelling_is_forgiving(self):
        self.assertEqual(self.qreep("osd", "show-message", "two words", "3000").stdout, "osd|showMessage|two words|3000|")

    def test_wrong_use_says_the_right_one(self):
        self.assertIn("qreep doctor later <id> <time>", self.qreep("doctor", "later", "x").stderr)
        self.assertIn("qreep list doctor", self.qreep("doctor", "nope").stderr)
        self.assertIn("Did you mean: doctor?", self.qreep("doc").stderr)

    def test_list_has_every_command(self):
        text = self.qreep("list").stdout
        for part in ("doctor", "later <id> <time>", "togglePanel", "stop", "showMessage <message> <durationMs>"):
            self.assertIn(part, text)

    def test_completion(self):
        def values(*words):
            return [line.split("\t")[0] for line in self.qreep("--complete", *words).stdout.splitlines()]

        self.assertEqual(values(), ["list", "borg", "doctor", "focus", "osd"])
        self.assertEqual(values("list"), ["borg", "doctor", "focus", "osd"])
        self.assertEqual(values("doctor"), ["later", "toggle"])
        self.assertEqual("".join(values("doctor", "toggle")), "")
        self.assertEqual("".join(values("nope")), "")

    def test_exit_codes(self):
        self.assertEqual(self.qreep("doctor", CODE="7").returncode, 7)
        dead = self.qreep("list", DEAD="1")
        self.assertEqual(dead.returncode, 1)
        self.assertIn("not running", dead.stderr)


if __name__ == "__main__":
    unittest.main()
