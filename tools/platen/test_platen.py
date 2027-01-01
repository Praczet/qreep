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
        self.assertEqual(self.page.read_text().count("coffee"), 1)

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

    def test_drafts_are_listed_filed_and_thrown_away(self):
        for text in ("one", "two", "three"):
            note = self.run_platen("open", "new")
            self.run_platen("keep", note={**note, "date": DAY, "text": text, "tags": ["#eos"]})
        saved = self.save(self.journal(), "page")
        self.run_platen("keep", note={**saved, "text": "page, changed"})
        drafts = {draft["text"]: draft for draft in self.run_platen("drafts")["drafts"]}
        self.assertEqual(list(drafts), ["page, changed", "three", "two", "one"])
        self.assertEqual([draft["changed"] for draft in drafts.values()], [True, False, False, False])

        left = self.run_platen("file", "--id", drafts["two"]["id"])
        self.assertIn("Saved to the journal", left["message"])
        self.assertIn("- two #eos\n", self.page.read_text())
        before = self.page.read_text()
        self.run_platen("discard", "--id", drafts["one"]["id"])
        left = self.run_platen("discard", "--id", drafts["page, changed"]["id"])
        self.assertEqual([draft["text"] for draft in left["drafts"]], ["three"])
        self.assertEqual(self.page.read_text(), before)
        self.assertEqual(self.journal()["text"], "page")

        self.run_platen("restore", "--id", drafts["one"]["id"])
        left = self.run_platen("restore", "--id", drafts["page, changed"]["id"])
        self.assertEqual({draft["text"] for draft in left["drafts"]}, {"page, changed", "three", "one"})
        self.run_platen("file", "--id", drafts["two"]["id"], fails=True)
        self.run_platen("restore", "--id", drafts["three"]["id"], fails=True)
        self.save(self.journal(), "page, changed")
        self.assertEqual(self.page.read_text().count("page"), 1)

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

    def today(self):
        return self.base / f"graph/journals/{datetime.date.today():%Y_%m_%d}.md"

    def test_step_through_notes(self):
        self.assertTrue(self.run_platen("open", "older", "--id", "nothing")["end"])
        ids = []
        for text in ("a", "b", "c"):
            note = self.run_platen("open", "new")
            ids.append(note["id"])
            self.run_platen("keep", note={**note, "text": text})
        self.save(self.run_platen("open", "note", "--id", ids[0]), "a")  # Saving does not reorder.
        fresh = self.run_platen("open", "older", "--id", "fresh-one")
        self.assertEqual((fresh["text"], fresh["message"][:11]), ("c", "Note 3 of 3"))
        self.assertIn("draft", fresh["message"])
        self.assertEqual(self.run_platen("open", "older", "--id", ids[2])["text"], "b")
        first = self.run_platen("open", "older", "--id", ids[1])
        self.assertEqual(first["text"], "a")
        self.assertIn(": saved.", first["message"])
        self.assertIn("oldest", self.run_platen("open", "older", "--id", ids[0])["message"])
        self.assertIn("newest", self.run_platen("open", "newer", "--id", ids[2])["message"])
        self.assertEqual(self.run_platen("open", "newer", "--id", ids[0])["text"], "b")

    def test_move_a_draft(self):
        self.today().write_text(OTHERS)
        self.save(self.run_platen("open", "journal"), "Morning")
        before = self.today().read_text()
        note = {**self.run_platen("open", "new"), "text": "milk\n- eggs"}
        self.run_platen("keep", note=note)
        page = self.run_platen("move", "--template", "month", note=note)
        self.assertEqual((page["text"], page["template"], page["dirty"]), ("Morning\n\nmilk\n- eggs", "month", True))
        self.assertEqual(self.today().read_text(), before)
        self.assertEqual(self.run_platen("open", "last")["id"], page["id"])
        self.assertTrue((self.base / f"data/moved/{note['id']}.json").exists())
        self.save(page, page["text"])
        self.assertEqual(self.today().read_text(), before.rstrip("\n") + "\n\n  milk\n\t- eggs\n")

    def test_move_a_saved_note(self):
        self.today().write_text("- mine\n")
        note = self.save(self.run_platen("open", "new"), "milk")
        self.today().write_text(self.today().read_text() + "- also mine\n")
        page = self.run_platen("move", note=note)
        self.assertIn("removes", page["message"])
        self.assertEqual(self.today().read_text().count("milk"), 1)
        # Kept once more in between: the old entry must not be forgotten.
        self.run_platen("keep", note={**page, "text": "milk, bread"})
        result = self.save(page, "milk, bread")
        self.assertFalse(result["attention"])
        text = self.today().read_text()
        self.assertTrue(text.startswith("- mine\n- also mine\n- milk, bread\n  id:: "), text)
        self.assertEqual(text.count("id::"), 1)

    def test_move_from_another_day(self):
        self.page.write_text("- a\n")
        note = self.save({**self.run_platen("open", "new"), "date": DAY}, "old")
        self.page.write_text(self.page.read_text() + "- z\n")
        page = self.run_platen("move", note=note)
        self.save(page, page["text"])
        if self.today() != self.page:
            self.assertEqual(self.page.read_text(), "- a\n- z\n")
        self.assertIn("- old\n", self.today().read_text())

    def test_move_keeps_an_entry_changed_in_logseq(self):
        note = self.save(self.run_platen("open", "new"), "milk")
        page = self.run_platen("move", note=note)
        self.today().write_text(self.today().read_text().replace("- milk", "- oat milk"))
        result = self.save(page, page["text"])
        self.assertTrue(result["attention"])
        self.assertIn("changed in Logseq", result["message"])
        self.assertIn("- oat milk\n", self.today().read_text())
        self.assertIn("- milk\n", self.today().read_text())

    def test_move_refusals(self):
        self.assertIn("already", self.run_platen("move", note={**self.journal(), "text": "x"}, fails=True))
        self.assertIn("empty", self.run_platen("move", note=self.run_platen("open", "new"), fails=True))

    def test_template_tags(self):
        tags = ["#eos", "#project", "#note"]
        note = {**self.run_platen("open", "new", "--template", "eos"), "date": DAY, "tags": tags}
        note = {**self.save(note, "Login fails\n- check WARD"), "tags": tags}
        self.assertTrue(self.page.read_text().startswith("- Login fails #eos #project #note\n  id:: "))
        again = self.run_platen("open", "last")
        self.assertEqual((again["text"], again["dirty"]), ("Login fails\n- check WARD", False))
        # A tag typed by hand is not added twice; the block stays one.
        self.save(note, "Login fails #EOS again")
        self.assertTrue(self.page.read_text().startswith("- Login fails #EOS again #project #note\n"))
        self.page.write_text(self.page.read_text().replace("Login", "Sign-in"))
        self.assertEqual(self.run_platen("open", "last")["text"], "Sign-in fails #EOS again")
        self.save({**note, "tags": []}, "Sign-in fails")
        self.assertEqual(self.page.read_text().split("\n")[0], "- Sign-in fails")
        self.assertEqual(self.page.read_text().count("id::"), 1)

    def test_tags_before_code(self):
        note = {**self.run_platen("open", "new"), "date": DAY, "tags": ["#eos"]}
        self.save(note, "```\ncode\n```")
        self.assertRegex(self.page.read_text(), r"^- #eos\n  id:: \S+\n  ```\n  code\n  ```\n$")
        self.assertEqual(self.run_platen("open", "last")["text"], "```\ncode\n```")

    def test_tags_move_along(self):
        note = {**self.run_platen("open", "new"), "tags": ["#eos"]}
        note = {**self.save(note, "bug"), "tags": ["#eos"]}
        page = self.run_platen("move", note=note)
        self.assertEqual(page["text"], "bug #eos")
        self.assertFalse(self.save(page, page["text"])["attention"])
        self.assertEqual(self.today().read_text().count("bug"), 1)

    def test_bad_tags(self):
        self.assertIn("tags", self.run_platen("save", note={**self.journal(), "text": "x", "tags": ["eos"]}, fails=True))
        self.assertFalse(self.page.exists())

    BOOK = ("type:: book\ntitle:: Unsouled\nauthor:: [[Will Wight]]\nseries:: [[Cradle]]\nrating:: 5\n\n"
            "- ## One-line takeaway\n\t- Born Unsouled.\n- ## Main characters\n\t- Lindon — sacred artist\n\t\t- stubborn\n- ## Personal note\n\t-\n")

    def book(self, text=BOOK):
        path = self.base / "graph/pages/Unsouled.md"
        path.parent.mkdir(exist_ok=True)
        path.write_text(text)
        return path

    def test_page_round_trip(self):
        path = self.book()
        note = self.run_platen("open", "page", "--page", "Unsouled")
        self.assertEqual(note["text"], "## One-line takeaway\n- Born Unsouled.\n\n## Main characters\n- Lindon — sacred artist\n  - stubborn\n\n## Personal note\n- ")
        self.assertEqual((note["book"]["author"], note["book"]["series"], note["template"], note["dirty"]), ("Will Wight", "Cradle", "book", False))
        self.save(note, note["text"])
        self.assertEqual(path.read_text(), self.BOOK)
        self.save(note, note["text"] + "Loved it\n- twice")
        self.assertEqual(path.read_text(), self.BOOK[:-3] + "\t- Loved it\n\t- twice\n")
        self.assertEqual(self.run_platen("open", "last")["id"], note["id"])
        self.assertEqual(list((self.base / "graph/journals").iterdir()), [])

    def test_page_keeps_new_properties_and_loads_changes(self):
        path = self.book()
        note = self.run_platen("open", "page", "--page", "Unsouled")
        path.write_text(self.BOOK.replace("rating:: 5", "rating:: 4"))
        self.assertFalse(self.save(note, note["text"] + " good")["attention"])
        self.assertIn("rating:: 4\n", path.read_text())
        path.write_text(path.read_text().replace("Born", "Reborn"))
        self.assertIn("Reborn", self.run_platen("open", "page", "--page", "Unsouled")["text"])

    def test_page_changed_on_both_sides(self):
        path = self.book()
        note = self.run_platen("open", "page", "--page", "Unsouled")
        theirs = self.BOOK.replace("Born", "Reborn")
        path.write_text(theirs)
        result = self.save(note, "## Personal note\n- mine")
        self.assertTrue(result["attention"])
        self.assertTrue(path.read_text().startswith(theirs))
        self.assertTrue(path.read_text().endswith("\t- ## Personal note\n\t\t- mine\n"))

    def test_page_shapes_stay(self):
        for body in ("\t- ## One\n\t\t-\n\t- ## Two\n\t\t- x\n", "- intro\n- ## One\n\t- a\n\t  id:: 1-2\n\t  more\n- loose\n", "text only\n"):
            path = self.book("type:: book\n\n" + body)
            for old in (self.base / "data/notes").glob("page-*"):
                old.unlink()
            note = self.run_platen("open", "page", "--page", "Unsouled")
            self.save(note, note["text"])
            self.assertIn(path.read_text(), ("type:: book\n\n" + body, "type:: book\n\n- text only\n"))

    def test_a_draft_of_a_page_that_is_not_there_yet(self):
        (self.base / "graph/pages").mkdir()
        (self.base / "data/notes").mkdir(parents=True)
        picture, target, page = self.base / "data/tea.jpg", self.base / "graph/assets/recipes/tea.jpg", self.base / "graph/pages/Tea.md"
        picture.write_bytes(b"x")
        text = "- ## Steps\n\t- ```bymysoul\n\t  a -> b\n\n\t  c\n\t  ```\n- ## About\n  taste:: sweet"
        draft = {**platen.new_note(platen.page_note_id("Tea"), "book", DAY), "page": "Tea", "text": text, "updated": "x",
                 "new": {"top": "type:: recipe\ntitle:: Tea time\n", "picture": {"from": str(picture), "to": "assets/recipes/tea.jpg"}, "look": ["Look at the sugar."]}}
        place = self.base / "data/notes" / f"{draft['id']}.json"
        place.write_text(json.dumps(draft))
        note = self.run_platen("open", "page", "--page", "Tea")
        self.assertEqual((note["text"], note["dirty"], note["book"]["title"]), (text, True, "Tea time"))
        self.assertTrue(note["message"].endswith("Ctrl+Enter makes it. Look at the sugar."))
        self.assertEqual([one["page"] for one in self.run_platen("drafts")["drafts"]], ["Tea"])
        self.assertFalse(page.exists() or target.exists())
        # Somebody was faster: nothing is written over it, and the draft stays.
        page.write_text("- mine\n")
        self.assertIn("nothing was written", self.run_platen("save", note={**note, "text": text}, fails=True))
        self.assertEqual(page.read_text(), "- mine\n")
        page.unlink()
        saved = self.save(note, text + "\n  kind:: drink")
        self.assertEqual(page.read_text(), f"type:: recipe\ntitle:: Tea time\n\n{text}\n  kind:: drink\n")
        self.assertEqual((saved["dirty"], target.read_bytes(), picture.exists()), (False, b"x", False))
        # From now on it is a page like any other.
        self.save(self.run_platen("open", "page", "--page", "Tea"), text)
        self.assertEqual(page.read_text(), f"type:: recipe\ntitle:: Tea time\n\n{text}\n")

    def test_page_refusals(self):
        self.assertIn("no page", self.run_platen("open", "page", "--page", "Nothing", fails=True))
        self.assertIn("not the name", self.run_platen("open", "page", "--page", "../x", fails=True))
        path = self.book()
        note = self.run_platen("open", "page", "--page", "Unsouled")
        self.assertIn("stays there", self.run_platen("move", note=note, fails=True))
        path.unlink()
        self.assertIn("gone", self.run_platen("save", note={**note, "text": "mine"}, fails=True))
        self.assertIn('"mine"', (self.base / f"data/notes/{note['id']}.json").read_text())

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
