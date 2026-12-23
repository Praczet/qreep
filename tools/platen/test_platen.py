#!/usr/bin/env python3
"""Run with: python3 tools/platen/test_platen.py"""
import datetime
import importlib.machinery
import importlib.util
import json
import os
import random
import subprocess
import tempfile
import unittest
from pathlib import Path

PLATEN = Path(__file__).with_name("platen")
loader = importlib.machinery.SourceFileLoader("platen", str(PLATEN))
loader_spec = importlib.util.spec_from_loader("platen", loader)
platen = importlib.util.module_from_spec(loader_spec)
import sys  # noqa: E402
sys.dont_write_bytecode = True
loader.exec_module(platen)

DAY = "2026-12-23"
OTHERS = "- first entry\n  prop:: x\n\t- child\n- ```sql\n  select 1;\n\n  - not a block\n  ```\n-"


class PlatenTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.base = Path(temp.name)
        (self.base / "graph/journals").mkdir(parents=True)
        self.page = self.base / "graph/journals/2026_12_23.md"

    def run_platen(self, *args, note=None, fails=False):
        result = subprocess.run([str(PLATEN), *args], input=json.dumps(note) if note else "", capture_output=True, text=True,
                                env={**os.environ, "PLATEN_LOGSEQ_DIR": str(self.base / "graph"), "PLATEN_DATA_DIR": str(self.base / "data")})
        self.assertEqual(result.returncode, 1 if fails else 0, result.stderr)
        return result.stderr if fails else json.loads(result.stdout)

    def journal(self):
        return self.run_platen("open", "journal", "--date", DAY)

    def save(self, note, text):
        return self.run_platen("save", note={**note, "text": text})

    def test_round_trip_leaves_other_entries_alone(self):
        self.page.write_text(OTHERS)
        note = self.save(self.journal(), "Hello\n\nworld\n- a child")
        self.assertFalse(note["dirty"])
        first = self.page.read_text()
        self.assertTrue(first.startswith(OTHERS + "\n- Hello\n  id:: "))
        again = self.journal()
        self.assertEqual(again["text"], "Hello\n\nworld\n- a child")
        self.save(again, again["text"] + "\nmore")
        second = self.page.read_text()
        self.assertEqual(second, first.rstrip("\n") + "\n  more\n")

    def test_entry_added_below_survives(self):
        self.save(self.journal(), "one")
        self.page.write_text(self.page.read_text() + "\n- added later\n\t- kid\n")
        self.save(self.journal(), "one\ntwo")
        text = self.page.read_text()
        self.assertTrue(text.endswith("  two\n\n- added later\n\t- kid\n"), text)
        self.assertEqual(text.count("id::"), 1)

    def test_logseq_edit_is_loaded(self):
        self.save(self.journal(), "tea")
        self.page.write_text(self.page.read_text().replace("tea", "coffee").replace("  id::", "  collapsed:: true\n  id::"))
        note = self.journal()
        self.assertEqual(note["text"], "coffee")
        self.assertIn("Logseq", note["message"])
        self.save(note, "coffee!")
        self.assertIn("collapsed:: true", self.page.read_text())

    def test_edit_on_both_sides_keeps_both(self):
        note = self.save(self.journal(), "tea")
        self.page.write_text(self.page.read_text().replace("tea", "coffee"))
        result = self.save(note, "tea with milk")
        self.assertIn("Both versions", result["message"])
        self.assertTrue(result["attention"])
        text = self.page.read_text()
        self.assertIn("- coffee\n", text)
        self.assertIn("- tea with milk\n", text)
        self.save(result, "tea, black")
        self.assertEqual(self.page.read_text().count("- "), 2)

    def test_deleted_block_comes_back_on_save(self):
        note = self.save(self.journal(), "tea")
        self.page.write_text("- other\n")
        self.save(note, "tea")
        self.assertTrue(self.page.read_text().startswith("- other\n- tea\n"))

    def test_draft_never_touches_the_journal(self):
        note = self.run_platen("open", "new")
        self.run_platen("keep", note={**note, "text": "half a thou"})
        self.assertFalse(self.page.exists())
        self.assertEqual(list((self.base / "graph/journals").iterdir()), [])
        last = self.run_platen("open", "last")
        self.assertEqual((last["text"], last["dirty"], last["id"]), ("half a thou", True, note["id"]))

    def test_journal_template_can_change(self):
        self.assertEqual(self.journal()["template"], "calendar")
        self.save(self.journal(), "tea")
        month = self.run_platen("open", "journal", "--date", DAY, "--template", "month")
        self.assertEqual((month["template"], month["text"]), ("month", "tea"))
        self.save(month, "tea!")
        self.assertEqual(self.journal()["template"], "month")

    def test_open_by_id(self):
        a = self.run_platen("open", "new")
        self.assertTrue(self.run_platen("open", "note", "--id", a["id"])["fresh"])
        self.run_platen("keep", note={**a, "text": "a"})
        self.run_platen("keep", note={**self.journal(), "text": "later"})
        self.assertEqual(self.run_platen("open", "note", "--id", a["id"])["text"], "a")
        self.assertIn("not a note id", self.run_platen("open", "note", "--id", "../x", fails=True))

    def test_empty_draft_leaves_nothing(self):
        self.run_platen("keep", note={**self.run_platen("open", "new"), "text": "  \n"})
        self.assertTrue(self.run_platen("open", "last")["fresh"])

    def test_last_is_the_latest(self):
        a = self.run_platen("open", "new")
        b = self.run_platen("open", "new")
        self.run_platen("keep", note={**a, "text": "a"})
        self.run_platen("keep", note={**b, "text": "b"})
        self.run_platen("keep", note={**a, "text": "a2"})
        (self.base / "data/notes/broken.json").write_text("{")
        self.assertEqual(self.run_platen("open", "last")["text"], "a2")

    def test_refusals(self):
        note = self.save(self.journal(), "tea")
        before = self.page.read_text()
        self.assertIn("empty", self.run_platen("save", note={**note, "text": " \n"}, fails=True))
        self.assertIn("not a note id", self.run_platen("save", note={**note, "id": "../../x"}, fails=True))
        self.assertIn("not a date", self.run_platen("open", "journal", "--date", "soon", fails=True))
        self.assertEqual(self.page.read_text(), before)

    def test_missing_journal_folder_keeps_the_text(self):
        note = self.journal()
        (self.base / "graph/journals").rmdir()
        self.assertIn("draft", self.run_platen("save", note={**note, "text": "tea"}, fails=True))
        self.assertEqual(self.run_platen("open", "last")["text"], "tea")

    def test_windows_line_endings_stay(self):
        self.page.write_bytes(b"- a\r\n- b\r\n")
        self.save(self.journal(), "x\ny")
        data = self.page.read_bytes()
        self.assertTrue(data.startswith(b"- a\r\n- b\r\n- x\r\n"))
        self.assertEqual(data.count(b"\n"), data.count(b"\r\n"))

    def test_random_text_survives_the_journal(self):
        rng = random.Random(7)
        pieces = ["", "word", "- item", "-", "  indented", "\ttab", "```", "# head", "key:: value", "> quote", "zażółć 🙂", "* star", "TODO x"]
        for _ in range(3000):
            text = platen.clean("\n".join(rng.choice(pieces) for _ in range(rng.randint(1, 7))))
            if not text:
                continue
            page = OTHERS + "\n" + platen.render_block(text, ["id:: abc"]) + "\n" + rng.choice(["", "\n", "- next\n"])
            place = platen.find_block(page, "abc")
            self.assertEqual(platen.parse_block(page[place[0]:place[1]]), (text, ["id:: abc"]), page)
            self.assertEqual(page[:place[0]], OTHERS + "\n")


if __name__ == "__main__":
    unittest.main()
