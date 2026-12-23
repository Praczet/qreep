#!/usr/bin/env python3
"""Offline: the book sources and the AI are stand-ins. Run: python3 tools/platen/test_book.py"""
import contextlib
import importlib.machinery
import importlib.util
import io
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.dont_write_bytecode = True
from platen_books import BookError, covers, interview, metadata, page, search, shelf, writer  # noqa: E402

loader = importlib.machinery.SourceFileLoader("book_tool", str(HERE / "book"))
tool = importlib.util.module_from_spec(importlib.util.spec_from_loader("book_tool", loader))
loader.exec_module(tool)

FOUND = {"title": "The Curse of Chalion", "authors": ["Lois McMaster Bujold"], "year": 1991, "isbn": "9780380818600", "series": "",
         "volume": "", "subjects": [], "cover": "https://covers/1-L.jpg", "coverSource": "https://openlibrary.org/works/OL1W",
         "work": "OL1W", "editions": 31}
CONTENT = {"known": True, "premise": ["A soldier:: returns\nhome."], "themes": ["Duty"], "genres": ["Fantasy", "Political fantasy"],
           "characters": [{"name": "Cazaril", "role": "tutor", "seen": "blurb"}, {"name": "X", "role": "SPOILER", "seen": "later"}],
           "world": [{"name": "Chalion", "text": "a kingdom", "seen": "opening"}], "magic": []}
TEMPLATE = "- template:: other\n\t- ## No\n- template:: book\n  type:: book\n\t- ## One-line takeaway\n\t\t-\n\t- ## What it’s about\n\t\t-\n\t- ## Main characters\n\t\t-\n\t- ## Mine\n- Daily\n\t- ## No\n"
JPEG = b"\xff\xd8\xff" + b"x" * 2000


class BookTests(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)
        self.graph = Path(self.folder.name)
        (self.graph / "pages").mkdir()
        (self.graph / "pages/Templates.md").write_text(TEMPLATE)
        self.content = mock.Mock(return_value=json.loads(json.dumps(CONTENT)))
        providers = {"claude": lambda prompt, schema, model, timeout: self.content(prompt)}
        for patch in (mock.patch.dict(os.environ, {"PLATEN_LOGSEQ_DIR": str(self.graph), "PLATEN_DATA_DIR": str(self.graph / "data")}), mock.patch.object(tool, "blurb_of", lambda work: ""),
                      mock.patch.object(covers, "fetch", lambda url, timeout: JPEG), mock.patch.dict(writer.PROVIDERS, providers)):
            patch.start()
            self.addCleanup(patch.stop)

    def run_tool(self, *args, book=None, fails=False):
        out, err = io.StringIO(), io.StringIO()
        with mock.patch.object(sys, "argv", ["book", *args]), mock.patch.object(sys, "stdin", io.StringIO(json.dumps(book))), \
                contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            self.assertEqual(tool.main(), 1 if fails else 0, err.getvalue())
        return err.getvalue() if fails else json.loads(out.getvalue())

    def test_page(self):
        answer = self.run_tool("write", book={**FOUND, "year": 2001, "series": "World of the Five Gods", "volume": "1", "genres": ["fantasy"]})
        text = (self.graph / f"pages/{answer['page']}.md").read_text()
        self.assertEqual(text, """type:: book
title:: The Curse of Chalion
author:: [[Lois McMaster Bujold]]
series:: [[World of the Five Gods]]
volume:: 1
published:: 2001
isbn:: 9780380818600
tags:: #Books #Fantasy #PoliticalFantasy
status:: in-progress
medium:: Kindle
rating::
finished:: 0000-00-00
cover:: ![cover](../assets/books/curse-chalion.jpg)
cover-source:: https://openlibrary.org/works/OL1W

- ## One-line takeaway
	-
- ## What it’s about
	- A soldier: returns home.
- ## World and magic system
	- **Chalion** — a kingdom
- ## Themes
	- Duty
- ## Main characters
	- Cazaril — tutor
- ## Mine
	-
""")
        self.assertEqual((self.graph / "assets/books/curse-chalion.jpg").read_bytes(), JPEG)

    def test_an_existing_page_is_never_changed(self):
        mine = self.graph / "pages/the curse of chalion.md"
        mine.write_text("type:: book\ntitle:: The Curse of Chalion\nauthor:: [[L. M. Bujold]]\n\n- mine\n")
        before = mine.read_text()
        answer = self.run_tool("write", book=FOUND)
        self.assertEqual((answer["created"], answer["page"]), (False, "the curse of chalion"))
        self.content.assert_not_called()
        self.assertEqual(mine.read_text(), before)

    def test_another_page_with_that_name(self):
        other = self.graph / "pages/The Curse of Chalion.md"
        other.write_text("type:: series\n")
        self.assertEqual(self.run_tool("write", "--no-ai", book=FOUND)["page"], "The Curse of Chalion (Lois McMaster Bujold)")
        self.assertEqual(other.read_text(), "type:: series\n")
        with self.assertRaises(FileExistsError):
            page.create(other, b"x")

    def test_unknown_facts_stay_out(self):
        self.content.return_value = {**CONTENT, "known": False}
        answer = self.run_tool("write", book={**FOUND, "year": None, "isbn": "", "cover": ""})
        text = (self.graph / "pages/The Curse of Chalion.md").read_text()
        for key in ("published::", "isbn::", "series::", "volume::", "cover::", "Cazaril"):
            self.assertNotIn(key, text)
        self.assertIn("does not know", answer["message"])
        self.assertIn("No cover", answer["message"])

    def test_no_page_when_the_ai_fails(self):
        self.content.side_effect = BookError("limit reached")
        self.assertIn("limit", self.run_tool("write", book=FOUND, fails=True))
        self.content.side_effect = None
        self.content.return_value = {"known": "yes"}
        self.assertIn("cannot be used", self.run_tool("write", book=FOUND, fails=True))
        self.assertFalse((self.graph / "pages/The Curse of Chalion.md").exists())

    def test_search_corrects_and_checks(self):
        self.content.return_value = {"books": [{"title": "The Curse of Chalion", "author": "Bujold"}]}

        def look(query, title="", author=""):
            return [json.loads(json.dumps(FOUND))] if title else [{**FOUND, "title": "Will Eisner's The Spirit", "authors": ["Will Eisner"]}]

        entity = {"claims": {
            "P648": [{"mainsnak": {"datavalue": {"value": "OL1W"}}}],
            "P577": [{"mainsnak": {"datavalue": {"value": {"time": "+2001-08-00T00:00:00Z", "precision": 10}}}}],
            "P179": [{"mainsnak": {"datavalue": {"value": {"id": "Q5"}}}, "qualifiers": {"P1545": [{"datavalue": {"value": "1"}}]}}]}}
        answers = [{"query": {"search": [{"title": "Q1"}]}}, {"entities": {"Q1": entity}},
                   {"entities": {"Q5": {"labels": {"en": {"value": "World of the Five Gods"}}}}}]
        with mock.patch.object(search, "look", look), mock.patch.object(metadata, "ask", mock.Mock(side_effect=answers)):
            answer = self.run_tool("search", "curs of chalon")
        self.assertTrue(answer["corrected"])
        book, = answer["matches"]
        self.assertEqual((book["year"], book["series"], book["volume"], book["checked"]), (2001, "World of the Five Gods", "1", True))
        with mock.patch.object(search, "look", look), mock.patch.object(metadata, "ask", mock.Mock(side_effect=BookError("busy"))):
            self.assertFalse(self.run_tool("search", "curs of chalon")["matches"][0]["checked"])

    def test_a_good_title_needs_no_ai(self):
        with mock.patch.object(search, "look", lambda *args: [dict(FOUND)]), mock.patch.object(metadata, "ask", mock.Mock(side_effect=BookError("x"))):
            self.assertFalse(self.run_tool("search", "the curse of chalion")["corrected"])
        self.content.assert_not_called()

    def test_series_keeps_its_name_here(self):
        books = [{"title": "Red Rising", "author": "Pierce Brown", "series": "Red Rising Saga"}]
        self.assertEqual(page.known_series({"series": "Red Rising", "authors": ["Pierce Brown"]}, books), "Red Rising Saga")
        self.assertEqual(page.known_series({"series": "Red Rising", "authors": ["Someone Else"]}, books), "Red Rising")

    def test_shelf(self):
        (self.graph / "pages/A.md").write_text("type:: book\ntitle:: A\nauthor:: [[B]], [[C]]\nstatus:: Finished\nrating:: 3.5\nfinished:: [[2026-03-22]]\n\n"
                                               "\t- ## One-line takeaway\n\t\t- Good.\n\t- ## Personal note\n\t\t-\n")
        (self.graph / "pages/D.md").write_text("title:: D\ntype:: book\nfinished:: 0000-00-00\n\n- ## Personal note\n\t- mine\n")
        (self.graph / "pages/S.md").write_text("type:: series\n")
        one, two = self.run_tool("shelf")["books"]
        self.assertEqual((one["author"], one["status"], one["rating"], one["finished"], one["takeaway"], one["stub"]),
                         ("B, C", "finished", 3.5, "2026-03-22", "Good.", True))
        self.assertEqual((two["finished"], two["rating"], two["stub"], two["cover"]), ("", 0, False, ""))

    def test_shelf_notes(self):
        (self.graph / "pages/A.md").write_text("type:: book\ntitle:: A\n\n- loose\n- ## Main characters\n\t- **Sevro** f**k \u2014 in [[Red Rising]]\n\t  id:: 6512-ab\n\t-\n")
        self.assertEqual(self.run_tool("shelf")["books"][0]["notes"],
                         [{"heading": "", "text": "loose"}, {"heading": "Main characters", "text": "Sevro f**k \u2014 in Red Rising"}])

    def talk(self, *args, text, fails=False):
        return self.run_tool(*args, "--page", "A", book={"text": text}, fails=fails)

    def test_interview(self):
        path = self.graph / "pages/A.md"
        path.write_text("type:: book\ntitle:: A\nmedium:: audio\n\n- ## One-line takeaway\n\t- Made by a machine.\n")
        before, notes = path.read_text(), self.graph / "data/notes"
        platen = tool.platen()
        with contextlib.redirect_stdout(io.StringIO()) as out:
            platen.answer(*platen.open_interview("A"))
        opened = json.loads(out.getvalue())
        self.assertEqual((opened["text"], opened["interview"]), ("» What stayed with you most from A?\n", "A"))
        self.assertEqual(platen.all_notes(), [])  # A question alone is no draft.
        self.assertIn("no answer yet", self.talk("interview", text=opened["text"], fails=True))
        self.content.assert_not_called()

        talk = opened["text"] + "Sevro.\nMaybe the end:: too."
        self.content.return_value = {"heard": "Sevro, then.", "question": "Why\nhim?", "enough": False}
        self.assertEqual(self.talk("interview", text=talk), {"question": "» Sevro, then. Why him?", "enough": False})
        self.assertIn('"answer": "Sevro.\\nMaybe the end:: too."', self.content.call_args[0][0])
        self.assertEqual(path.read_text(), before)

        self.content.return_value = {"sections": [{"heading": "Mine", "entries": ["- I liked:: him.", " "]}, {"heading": "One-line takeaway", "entries": ["Sevro."]},
                                                  {"heading": "Main characters", "entries": ["Sevro — maybe."]}, {"heading": "What it’s about", "entries": []}]}
        self.assertEqual(self.talk("compose", text=talk)["page"], "A")
        self.assertEqual(path.read_text(), before)  # Only a draft, until it is saved.
        draft = platen.open_page("A")[0]
        self.assertEqual(draft["text"], "## One-line takeaway\n- Sevro.\n- Made by a machine.\n\n## Main characters\n- Sevro — maybe.\n\n## Mine\n- I liked: him.")
        self.assertTrue(platen.is_draft(draft))
        self.assertEqual([entry.name[:5] for entry in notes.iterdir()], ["page-"])
        self.assertIn("Sevro", json.loads(next((self.graph / "data/interviews").iterdir()).read_text())["text"] + "Sevro")
        platen.file_note(draft)
        self.assertEqual(path.read_text(), "type:: book\ntitle:: A\nmedium:: audio\n\n- ## One-line takeaway\n\t- Sevro.\n\t- Made by a machine.\n"
                                           "- ## Main characters\n\t- Sevro — maybe.\n- ## Mine\n\t- I liked: him.\n")
        self.content.return_value = {"sections": [{"heading": "Invented", "entries": ["x"]}]}
        self.talk("compose", text=talk, fails=True)

    def test_interview_keeps_every_line_of_the_page(self):
        headings = ["One-line takeaway", "Main characters", "Personal note"]
        note = {"One-line takeaway": ["new"], "Main characters": ["who"], "Personal note": ["me"]}
        for text in ("", "loose", "## Personal note\n- old\n  - kid\n\n## Links\n- x", "- # A\n\t- deep\n- ## Main characters\n\t-\n- ## Links\n\t- x"):
            merged = interview.merge(text, note, headings).split("\n")
            for line in text.split("\n"):
                self.assertTrue(not line.strip(" \t-") or line in merged, (line, merged))
            for entry in ("new", "who", "me"):
                self.assertEqual(sum(line.strip() == "- " + entry for line in merged), 1, merged)
        self.assertEqual(interview.merge("## Personal note\n- old\n\n## Links\n- x", note, headings),
                         "## One-line takeaway\n- new\n\n## Main characters\n- who\n\n## Personal note\n- old\n- me\n\n## Links\n- x")

    def test_covers_only_for_the_right_book(self):
        for name, author in (("The Curse of Chalion", "Lois McMaster Bujold"), ("Other", "Nobody")):
            (self.graph / f"pages/{name}.md").write_text(f"type:: book\ntitle:: {name}\nauthor:: [[{author}]]\n")
        before = {path: path.read_bytes() for path in (self.graph / "pages").iterdir()}
        look = mock.Mock(return_value=[dict(FOUND)])
        with mock.patch.object(search, "look", look):
            found = dict(shelf.fetch_missing(self.graph))
            self.assertEqual(found["Other"], "")
            self.assertEqual(Path(found["The Curse of Chalion"]).read_bytes(), JPEG)
            look.reset_mock()
            self.assertEqual(list(shelf.fetch_missing(self.graph)), [])  # Nobody is asked twice.
            look.assert_not_called()
        self.assertEqual({path: path.read_bytes() for path in (self.graph / "pages").iterdir()}, before)
        self.assertTrue([book for book in self.run_tool("shelf")["books"] if book["title"].startswith("The Curse")][0]["cover"])

    def test_the_right_cover(self):
        book = {"author": "N. K. Jasmin"}
        self.assertTrue(shelf.is_it(book, "The Fifth Season", {"title": "The Fifth Season (Broken Earth)", "authors": ["N. K. Jemisin"]}))
        self.assertFalse(shelf.is_it(book, "The Fifth Season", {"title": "The Fifth Season", "authors": ["David Docherty"]}))
        self.assertFalse(shelf.is_it({"author": "Will Wight"}, "Wintersteel", {"title": "Oath of Wintersteel", "authors": ["Will Wight"]}))

    def test_finish(self):
        path = self.graph / "pages/A.md"
        rest = "rating:: 5\n\n- ## Personal note\n\t- status:: mine\n"
        path.write_text("type:: book\nStatus:: in-progress\nfinished:: 0000-00-00\n" + rest)
        self.run_tool("finish", "--page", "A", "--date", "2026-02-03")
        self.assertEqual(path.read_text(), "type:: book\nstatus:: finished\nfinished:: [[2026-02-03]]\n" + rest)
        self.assertEqual(self.run_tool("shelf")["books"][0]["finished"], "2026-02-03")
        self.run_tool("finish", "--page", "A", "--undo")
        self.assertEqual(path.read_text(), "type:: book\nstatus:: in-progress\nfinished:: 0000-00-00\n" + rest)
        # Missing properties go to the end of the head, line endings stay.
        path.write_bytes(b"type:: book\r\n\r\n- x\r\n")
        self.run_tool("finish", "--page", "A", "--date", "2026-02-03")
        self.assertEqual(path.read_bytes(), b"type:: book\r\nstatus:: finished\r\nfinished:: [[2026-02-03]]\r\n\r\n- x\r\n")

    def test_finish_refusals(self):
        path = self.graph / "pages/S.md"
        path.write_text("type:: series\n")
        for args, words in ((("S",), "not a book"), (("No",), "no page"), (("../S",), "no page"), (("S", "--date", "2999-01-01"), "not come"), (("S", "--date", "x"), "not a date")):
            self.assertIn(words, self.run_tool("finish", "--page", *args, fails=True))
        self.assertEqual(path.read_text(), "type:: series\n")

    def test_file_names(self):
        self.assertEqual(page.file_name("Who? What/Where: 1"), "Who%3F What___Where%3A 1.md")


if __name__ == "__main__":
    unittest.main()
