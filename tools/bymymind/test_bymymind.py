#!/usr/bin/env python3
"""Tests for the Markdown side of bymymind. Run: python3 tools/bymymind/test_bymymind.py"""

import html
import importlib.machinery
import importlib.util
import re
import sys
import tempfile
import unittest
from pathlib import Path

sys.dont_write_bytecode = True
tool = str(Path(__file__).with_name("bymymind"))
loader = importlib.machinery.SourceFileLoader("bymymind", tool)
spec = importlib.util.spec_from_loader("bymymind", loader)
bymymind = importlib.util.module_from_spec(spec)
loader.exec_module(bymymind)


def grow(source, path="/nowhere/A file.md"):
    return bymymind.grow(source, path)


def outline(found):
    """[(depth, words)], which is what a map is."""
    depths = []
    for node in found["nodes"]:
        depths.append(0 if node["parent"] < 0 else depths[node["parent"]] + 1)
    return [(depth, node["plain"]) for depth, node in zip(depths, found["nodes"])]


class Pictures(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = Path(folder.name).resolve()
        for name in ("a.png", "b c#1.png", "talk.mp3"):
            (self.folder / name).touch()

    def grow(self, source):
        found = grow(source, self.folder / "x.md")
        return found, {node["plain"]: [picture["alt"] for picture in node["pictures"]] for node in found["nodes"] if "pictures" in node}

    def test_a_picture_belongs_to_the_words_before_it(self):
        found, seen = self.grow("# T\n\n![top](a.png)\n\nWhat it is.\n\n## A\n\n![one](a.png)\n\ntext\n\n![two](a.png)\n![three](a.png)\n\n- x\n  - ![four](a.png)\n- y ![five](a.png)\n")
        self.assertEqual(seen, {"T": ["top"], "A": ["one"], "text": ["two", "three"], "x": ["four"], "y": ["five"]})
        self.assertEqual(outline(found), [(0, "T"), (1, "A"), (2, "text"), (2, "x"), (2, "y")])
        self.assertEqual(found["nodes"][0]["note"], "What it is.")

    def test_where_it_is_or_why_it_is_not_there(self):
        found, _ = self.grow("## A\n\n![](<b c#1.png>){:height 3, :width 4}\n\n![](gone.png)\n\n![](https://x.org/y.png)\n")
        there, gone, web = found["nodes"][1]["pictures"]
        self.assertEqual((there["path"], there["url"][-14:]), (str(self.folder / "b c#1.png"), "/b%20c%231.png"))
        self.assertEqual((gone["url"], gone["note"]), ("", f"There is no picture at {self.folder}/gone.png"))
        self.assertEqual((web["url"], "https://x.org/y.png" in web["note"]), ("", True))

    def test_badges_sound_and_the_web_in_a_sentence_stay_words(self):
        found, seen = self.grow("## A\n\n[![build](https://x.org/b.svg)](https://x.org)\n\nsee ![this](https://x.org/y.png)\n\n![talk](talk.mp3)\n")
        self.assertEqual(seen, {})
        self.assertEqual([words for _, words in outline(found)[2:]], ["build", "see this", "talk"])

    def test_a_bullet_that_is_only_a_picture_with_something_below_it(self):
        found, seen = self.grow("## A\n\n- ![](a.png)\n  - x\n")
        self.assertEqual(outline(found)[2:], [(2, "a.png"), (3, "x")])
        self.assertEqual(seen, {"a.png": [""]})


class Tree(unittest.TestCase):
    def test_headings_nest_and_the_first_sentence_goes_with_the_title(self):
        found = grow("# Top\n\nWhat it is.\n\n## A\n\ntext\n\n### B\n\n- one\n  - two\n\n## C\n")
        self.assertEqual(outline(found), [(0, "Top"), (1, "A"), (2, "text"), (2, "B"), (3, "one"), (4, "two"), (1, "C")])
        self.assertEqual(found["nodes"][0]["note"], "What it is.")
        self.assertEqual([node["count"] for node in found["nodes"]], [6, 4, 0, 2, 1, 0, 0])

    def test_what_stands_before_the_first_topic_gathers(self):
        found = grow("# T\n\n> said\n\none\n\n- x\n  - y\n\n## A\n\ntext\n")
        self.assertEqual(outline(found), [(0, "T"), (1, "Introduction"), (2, "said"), (2, "one"), (2, "x"), (3, "y"), (1, "A"), (2, "text")])
        self.assertEqual([node.get("intro", False) for node in found["nodes"][:3]], [False, True, False])
        self.assertEqual(found["nodes"][1]["count"], 4)
        # One alone needs no branch, and without topics they are the topics.
        self.assertEqual(outline(grow("# T\n\n> said\n\n## A\n"))[1:], [(1, "said"), (1, "A")])
        self.assertEqual(outline(grow("- x\n- y\n"))[1:], [(1, "x"), (1, "y")])

    def test_a_logseq_page_is_the_same_tree(self):
        found = grow("type:: map\n\n- ## A\n\tcollapsed:: true\n\t- one\n\t  :LOGBOOK:\n\t  CLOCK: [x]\n\t  :END:\n\t- DONE two\n- ## B\n")
        self.assertEqual(outline(found), [(0, "A file"), (1, "A"), (2, "one"), (2, "two"), (1, "B")])
        self.assertEqual(found["nodes"][1]["hints"], ["fold"])
        self.assertEqual(found["nodes"][3]["state"], "done")

    def test_a_line_with_a_colon_carries_the_list(self):
        self.assertEqual(outline(grow("## A\n\nThree:\n\n- x\n- y\n\nafter\n")),
                         [(0, "A file"), (1, "A"), (2, "Three:"), (3, "x"), (3, "y"), (2, "after")])

    def test_a_table_row_is_a_node(self):
        found = grow("## A\n\n| Name | Where | Who |\n|---|---|---|\n| key | `~/x` | me |\n")
        self.assertEqual(found["nodes"][2]["text"], "<b>key</b>  <code>~/x</code> · me")

    def test_numbers_and_tasks(self):
        found = grow("## A\n\n3. x\n4. y\n\n- [x] z\n- [ ] w\n")
        self.assertEqual([node.get("mark") for node in found["nodes"][2:4]], ["3.", "4."])
        self.assertEqual([node.get("state") for node in found["nodes"][4:]], ["done", "todo"])

    def test_the_tasks_of_logseq(self):
        found = grow("- TODO a\n  SCHEDULED: <2027-01-04 Mon>\n- DOING b\n- DONE c\n- CANCELED d\n- WAIT e\n- IN-PROGRESS f\n")
        self.assertEqual([(node["plain"], node.get("state")) for node in found["nodes"][1:]],
                         [("a", "todo"), ("b", "doing"), ("c", "done"), ("d", "canceled"), ("e", "todo"), ("f", "doing")])

    def test_a_word_that_is_no_task(self):
        found = grow("# T\n\n## TODO\n\n- DONE\n- x\n\n## B\n\nNOW we go.\n")
        self.assertEqual([(node["plain"], node.get("state")) for node in found["nodes"][1:]],
                         [("TODO", None), ("DONE", None), ("x", None), ("B", None), ("NOW we go.", None)])

    def test_code_keeps_its_shape(self):
        found = grow("## A\n\n```\nkey:: value\n  a < b\n1\n2\n3\n4\n```\n")
        node = found["nodes"][2]
        self.assertTrue(node["text"].startswith("key::&nbsp;value<br>&nbsp;&nbsp;a&nbsp;&lt;&nbsp;b<br>"))
        self.assertTrue(node["brief"].endswith("<br>…"))

    def test_code_gets_quiet_colours(self):
        node = grow("## A\n\n```mysql\nDELETE FROM x WHERE a = 'b' AND c < 4; -- gone\n```\n")["nodes"][2]
        self.assertIn("<k>DELETE</k>", node["text"])
        self.assertIn("<n>4</n>", node["text"])
        self.assertIn("<r>--&nbsp;gone</r>", node["text"])
        self.assertIn("&lt;", node["text"])
        self.assertIn("&#x27;b&#x27;", re.sub(r"</?q>", "", node["text"]))

    def test_a_branch_says_something(self):
        found = grow('# T\n\n## A\n<!-- map: "This is <b>, text" -->\nwords\n\n## B <!-- map: teal “why, \'so\'” star -->\n\n- one <!-- map: "' + "long words " * 9 + '" -->\n')
        says = {node["plain"]: node for node in found["nodes"]}
        self.assertEqual(says["A"]["say"], "This is &lt;b&gt;, text")
        self.assertEqual((says["B"]["say"], says["B"]["hints"]), ("why, &#x27;so&#x27;", ["teal", "star"]))
        self.assertNotIn("sayBrief", says["A"])
        self.assertEqual(says["one"]["sayBrief"], "long words " * 3 + "long words…")
        self.assertNotIn("say", says["words"])
        self.assertEqual(found["problems"], [])

    def test_a_branch_text_that_cannot_be_shown_is_told(self):
        found = grow('# T <!-- map: "no branch" -->\n\n## A <!-- map: teal "open -->\n\n## B <!-- map: taal "x" -->\n')
        self.assertEqual(len(found["problems"]), 3)
        self.assertIn("title has no branch", found["problems"][0])
        self.assertIn("second quote", found["problems"][1])
        self.assertIn("taal", found["problems"][2])
        self.assertEqual([node.get("say") for node in found["nodes"]], [None, None, "x"])

    def test_a_dotted_line_leads_to_another_node(self):
        found = grow('# T\n\n## Tea\n\n- Cake, with <b>\n\n## Cake\n<!-- map: teal "on it" ~> tea “see & read” ~> ## T, star -->\n\n'
                     '## X <!-- map: ~> cake -->\n\n## Y <!-- map: ~> Cake ~> cak -->\n')
        nodes = {node["plain"]: node for node in found["nodes"]}
        at = [node["plain"] for node in found["nodes"]].index
        self.assertEqual(found["problems"], [])
        cake = nodes["Cake"]
        self.assertEqual((cake["say"], cake["hints"]), ("on it", ["teal", "star"]))
        self.assertEqual(cake["links"], [{"to": at("Tea"), "say": "see &amp; read"}, {"to": 0, "say": ""}])
        self.assertEqual(nodes["X"]["links"][0]["to"], at("Cake"))
        self.assertEqual([link["to"] for link in nodes["Y"]["links"]], [at("Cake"), at("Cake")])
        self.assertNotIn("links", nodes["Tea"])

    def test_a_dotted_line_to_nowhere_is_told(self):
        found = grow('# T\n\n## Branch I <!-- map: ~> Branch I -->\n\n## B <!-- map: ~> Brnch I "x" -->\n\n## C <!-- map: ~> -->\n\n## D <!-- map: ~> Gone "open -->\n\n## Gone <!-- map: hide -->\n')
        self.assertFalse(any("links" in node for node in found["nodes"]))
        told = "\n".join(found["problems"])
        self.assertEqual(len(found["problems"]), 5)
        self.assertIn("starts with “Brnch I” at “B”, so no dotted line is drawn. Did you mean “Branch I”?", told)
        self.assertIn("There is no name after ~> at “C”", told)
        self.assertIn("second quote", told)
        self.assertIn("“Gone” at “D”", told)

    def test_a_diagram_hangs_on_its_code(self):
        found = grow("# T\n\n## Make tea\n\n- How:\n  ```bymysoul\n  Boil -> Pour\n  ```\n\n## B\n\n```sql\nSELECT 1;\n```\n\n```bymysoul\n# later\n```\n")
        tea, sql, empty = [node for node in found["nodes"] if node["kind"] == "code"]
        self.assertEqual((tea["diagram"]["title"], len(tea["diagram"]["nodes"]), len(tea["diagram"]["edges"])), ("Make tea", 2, 1))
        self.assertIn("Boil", tea["text"])
        self.assertNotIn("diagram", sql)
        self.assertNotIn("diagram", empty)

    def test_a_wrapped_line_loses_nothing(self):
        line = "SELECT " + ", ".join(f"column_{number}" for number in range(20)) + " FROM x; -- <k> & done"
        node = grow(f"## A\n\n```sql\n{line}\n\nSELECT 1;\n```\n")["nodes"][2]
        lines = [html.unescape(re.sub(r"<.*?>", "", part)).replace("\xa0", " ") for part in node["text"].split("<br>")]
        self.assertEqual(lines[-2:], ["", "SELECT 1;"])
        self.assertEqual(lines[0] + "".join(part[4:] for part in lines[1:-2]), line)
        for part in node["text"].split("<br>"):
            self.assertEqual(len(re.findall(r"<[kqnr]>", part)), len(re.findall(r"</[kqnr]>", part)))

    def test_an_unknown_language_is_plain(self):
        self.assertEqual(grow("## A\n\n```nonsense\na b\n```\n")["nodes"][2]["text"], "a&nbsp;b")

    def test_a_long_text_is_cut_at_a_word_and_kept_whole(self):
        found = grow("## A\n\n**" + "word " * 80 + "end**\n")
        node = found["nodes"][2]
        self.assertTrue(node["text"].endswith("end</b>"))
        self.assertTrue(node["brief"].endswith("…</b>"))
        self.assertLess(len(node["brief"]), 200)

    def test_a_long_sentence_under_the_title_is_kept_whole_too(self):
        root = grow("# T\n\n" + "word " * 80 + "end.\n\n## A\n")["nodes"][0]
        self.assertTrue(root["note"].endswith("end."))
        self.assertTrue(root["noteBrief"].endswith("…"))
        self.assertLess(len(root["noteBrief"]), 200)
        self.assertNotIn("noteBrief", grow("# T\n\nShort.\n\n## A\n")["nodes"][0])

    def test_nothing_in_the_file_becomes_markup(self):
        found = grow('## A\n\n- `<img src="http://x">` <b>x</b> &lt;script&gt;\n- [x](javascript:alert)\n')
        self.assertEqual(found["nodes"][2]["text"], "<code>&lt;img src=&quot;http://x&quot;&gt;</code> x &lt;script&gt;")
        self.assertEqual(found["nodes"][3]["text"], "x")

    def test_keys_are_unique_and_survive_an_edit_elsewhere(self):
        before = grow("## A\n\n- x\n- x\n")
        after = grow("## New\n\n## A\n\n- x\n- x\n")
        keys = [node["key"] for node in before["nodes"]]
        self.assertEqual(len(set(keys)), len(keys))
        self.assertLess(set(keys), {node["key"] for node in after["nodes"]})

    def test_an_empty_file_is_only_a_title(self):
        self.assertEqual(outline(grow("")), [(0, "A file")])


class Books(unittest.TestCase):
    HEAD = "type:: book\ntitle:: Paladin\nauthor:: [[Lois Bujold]]\nseries:: [[Five Gods]]\nvolume:: 2\npublished:: 2003\nisbn:: 978\n"

    def book(self, more="", body="\n- ## A\n", cover=True):
        with tempfile.TemporaryDirectory() as folder:
            graph = Path(folder).resolve()
            for name in ("pages", "assets"):
                (graph / name).mkdir()
            if cover:
                (graph / "assets/p.jpg").write_text("")
            return grow(self.HEAD + "cover:: ![c](../assets/p.jpg)\n" + more + body, graph / "pages/Paladin.md")["nodes"]

    def test_a_book_says_what_its_properties_mean(self):
        root = self.book("status:: in-progress\nmedium:: Kindle\nrating::\nfinished:: 0000-00-00\n")[0]
        self.assertEqual(root["note"], "Lois Bujold · Five Gods 2 · 2003<br>reading now, on Kindle")
        self.assertTrue(root["book"])
        self.assertTrue(root["pictures"][0]["path"].endswith("/assets/p.jpg"))
        done = self.book("status:: Finished\nmedium:: audio\nrating:: 3.5\nfinished:: [[2026-03-02]]\n")[0]
        self.assertTrue(done["note"].endswith("<br>finished 2 March 2026, audiobook  ★★★½"))
        again = self.book("status:: in-progress\nmedium:: audio\nfinished:: [[2026-03-02]]\nhistory:: 2019, [[2026-03-02]] audio\n")[0]
        self.assertTrue(again["note"].endswith("<br>listening now, 3rd time"))

    def test_a_book_without_a_cover_and_a_sentence_that_is_not_its_note(self):
        nodes = self.book("status:: to-read\n", "\nLoose.\n\n## A\n", cover=False)
        self.assertNotIn("pictures", nodes[0])
        self.assertTrue(nodes[0]["note"].endswith("<br>to read"))
        self.assertEqual([node["plain"] for node in nodes], ["Paladin", "Loose.", "A"])

    def test_a_recipe_has_its_facts_under_its_name(self):
        found = grow("type:: recipe\ntitle:: Tea\ntime:: 5 min\nmakes:: 1 l\n\n- ## Steps\n\t- Boil it.\n- ## About\n  taste:: sweet\n  effort:: easy\n")["nodes"]
        self.assertEqual((found[0]["plain"], found[0]["note"]), ("Tea", "5 min · makes 1 l · easy<br>sweet"))
        self.assertEqual([node["plain"] for node in found[1:]], ["Steps", "Boil it."])
        # A heading called About with something to read stays.
        found = grow("type:: recipe\n\n- ## About\n  taste:: sweet\n\t- My grandmother made it.\n")["nodes"]
        self.assertEqual([node["plain"] for node in found[1:]], ["About", "My grandmother made it."])

    def test_other_pages_stay_what_they_are(self):
        for source in ("type:: note\n\n- x\n", "# T\n\nabout\n\ntype:: book\n\n- x\n"):
            self.assertNotIn("book", grow(source)["nodes"][0])


class Hints(unittest.TestCase):
    def test_a_hint_steers_and_is_not_text(self):
        found = grow("## A <!-- map: left star -->\n\n- x <!-- map: open -->\n- secret <!-- map: hide -->\n  - below\n")
        self.assertEqual(outline(found), [(0, "A file"), (1, "A"), (2, "x")])
        self.assertEqual([node["hints"] for node in found["nodes"]], [[], ["left", "star"], ["open"]])

    def test_a_colour_is_a_hint_too(self):
        found = grow("## A <!-- map: left teal star -->\n\n- x <!-- map: red -->\n")
        self.assertEqual([node["hints"] for node in found["nodes"][1:]], [["left", "teal", "star"], ["red"]])
        self.assertEqual(found["problems"], [])

    def test_a_hint_on_its_own_line_belongs_to_what_is_above(self):
        self.assertEqual(grow("## A\n\n<!-- map: left -->\n\n## B\n")["nodes"][1]["hints"], ["left"])

    def test_a_typo_is_told_and_other_comments_are_not(self):
        found = grow("## A <!-- map: strar -->\n\n- x <!-- a note to myself -->\n")
        self.assertEqual(len(found["problems"]), 1)
        self.assertIn("“strar” at “A”", found["problems"][0])
        self.assertIn("teal", found["problems"][0])


class Links(unittest.TestCase):
    def test_links_lead_to_other_maps_only_when_they_exist(self):
        with tempfile.TemporaryDirectory() as folder:
            pages = Path(folder).resolve() / "pages"
            pages.mkdir()
            (pages / "a___b.md").write_text("")
            (pages / "c.md").write_text("")
            found = grow("- [[a/b]]\n- [[gone]]\n- [see](c.md#part)\n- [web](https://x.org)\n", pages / "here.md")
        self.assertEqual([node["text"] for node in found["nodes"][1:]], [
            f'<a href="map:{pages}/a___b.md">a/b</a>', "gone",
            f'<a href="map:{pages}/c.md">see</a>', '<a href="https://x.org">web</a>'])


if __name__ == "__main__":
    unittest.main()
