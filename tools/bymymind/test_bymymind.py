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


class Tree(unittest.TestCase):
    def test_headings_nest_and_the_first_sentence_goes_with_the_title(self):
        found = grow("# Top\n\nWhat it is.\n\n## A\n\ntext\n\n### B\n\n- one\n  - two\n\n## C\n")
        self.assertEqual(outline(found), [(0, "Top"), (1, "A"), (2, "text"), (2, "B"), (3, "one"), (4, "two"), (1, "C")])
        self.assertEqual(found["nodes"][0]["note"], "What it is.")
        self.assertEqual([node["count"] for node in found["nodes"]], [6, 4, 0, 2, 1, 0, 0])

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


class Hints(unittest.TestCase):
    def test_a_hint_steers_and_is_not_text(self):
        found = grow("## A <!-- map: left star -->\n\n- x <!-- map: open -->\n- secret <!-- map: hide -->\n  - below\n")
        self.assertEqual(outline(found), [(0, "A file"), (1, "A"), (2, "x")])
        self.assertEqual([node["hints"] for node in found["nodes"]], [[], ["left", "star"], ["open"]])

    def test_a_hint_on_its_own_line_belongs_to_what_is_above(self):
        self.assertEqual(grow("## A\n\n<!-- map: left -->\n\n## B\n")["nodes"][1]["hints"], ["left"])

    def test_a_typo_is_told_and_other_comments_are_not(self):
        found = grow("## A <!-- map: strar -->\n\n- x <!-- a note to myself -->\n")
        self.assertEqual(len(found["problems"]), 1)
        self.assertIn("“strar” at “A”", found["problems"][0])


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
