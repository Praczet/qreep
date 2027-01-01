#!/usr/bin/env python3
"""Tests for reading and placing diagrams. Run: python3 tools/bymysoul/test_bymysoul.py"""

import importlib.machinery
import importlib.util
import re
import sys
import time
import unittest
from pathlib import Path

sys.dont_write_bytecode = True
tool = str(Path(__file__).with_name("bymysoul"))
loader = importlib.machinery.SourceFileLoader("bymysoul", tool)
spec = importlib.util.spec_from_loader("bymysoul", loader)
bymysoul = importlib.util.module_from_spec(spec)
loader.exec_module(bymysoul)
import soul_reading  # noqa: E402  (bymysoul knows where it is)

LANES = """lane Browser blue
form: [Login form]
bad[red]: [Wrong password]
lane Server
check: [Check it]
ok: {Right?}
form -> check -> ok
ok -no-> bad
bad -> form : try again
"""


def draw(code):
    return bymysoul.diagram(code)


def nodes(found):
    return {node["key"]: node for node in found["nodes"]}


def arrows(found):
    keys = [node["key"] for node in found["nodes"]]
    return [(keys[edge["from"]], edge["say"], keys[edge["to"]]) for edge in found["edges"]]


def grid(found):
    """The cells the way a `place` grid writes them."""
    spots = {(node["row"], col): node["key"] for node in found["nodes"] for col in range(node["col"], node["col"] + node["span"])}
    return [[spots.get((row, col), ".") for col in range(max(col for _, col in spots) + 1)] for row in range(max(row for row, _ in spots) + 1)]


class Reading(unittest.TestCase):
    def test_the_least_you_can_write(self):
        found = draw("start -> process -> done")
        self.assertEqual(arrows(found), [("start", "", "process"), ("process", "", "done")])
        self.assertEqual({node["shape"] for node in found["nodes"]}, {"step"})

    def test_brackets_are_shapes(self):
        found = draw("(a) -> [b] -> {c} -> [(d)]\ne[file]: [f]")
        self.assertEqual([node["shape"] for node in found["nodes"]], ["end", "step", "question", "data", "file"])

    def test_the_same_words_are_the_same_element(self):
        found = draw("(A bug) -> {Does it hurt?}\n{Does it hurt?} -yes-> [Fix it]\nlater: [Write it down]\n{Does it hurt?} -no-> [Write it down]")
        self.assertEqual(len(found["nodes"]), 4)
        self.assertEqual(arrows(found)[-1], ("Does it hurt?", "no", "later"))

    def test_an_arrow_says_something_in_three_ways(self):
        for line in ("a -try again-> b", "a -- try again --> b", "a -> b : try again", "a -> b: try again"):
            self.assertEqual(arrows(draw(line)), [("a", "try again", "b")], line)

    def test_a_hyphen_in_a_word_is_no_arrow(self):
        self.assertEqual(arrows(draw("re-heat it -not-yet-> [semi-dry -> x]")), [("re-heat it", "not-yet", "semi-dry -> x")])

    def test_a_name_has_options_and_a_time(self):
        node = draw("stew[strong, red]: [Simmer] | 2 h")["nodes"][0]
        self.assertEqual((node["text"], node["time"], node["colour"], node["strong"], node["bare"]), ("Simmer", "2 h", "red", True, False))
        self.assertEqual(draw("stew: [Simmer | 2 h]")["nodes"][0]["time"], "2 h")
        self.assertTrue(draw("a[star]: (b)")["nodes"][0]["strong"])

    def test_a_name_may_be_explained_later_or_inside_an_arrow(self):
        found = draw("a -> longer: [Simmer longer | 15 min] -> b\nb: (Done)")
        self.assertEqual({key: node["text"] for key, node in nodes(found).items()}, {"a": "a", "longer": "Simmer longer", "b": "Done"})
        self.assertEqual(nodes(draw("A[Start here] --> B{ok?}"))["B"]["shape"], "question")

    def test_lanes_hold_what_is_written_under_them(self):
        found = draw(LANES)
        self.assertEqual([(lane["name"], lane["colour"]) for lane in found["lanes"]], [("Browser", "blue"), ("Server", "")])
        self.assertEqual({key: node["lane"] for key, node in nodes(found).items()}, {"form": 0, "bad": 0, "check": 1, "ok": 1})
        self.assertEqual(nodes(draw(LANES + "check -> [Log it]"))["Log it"]["lane"], 1)

    def test_a_mistake_is_told_and_the_rest_is_drawn(self):
        for code, words in (("a[blink]: [b]", "“blink” at “a”"), ("a: [b]\na: [c]", "“a” is “b” already"), ("a -> [b", "has no “]”"),
                            ("a -> ", "leads nowhere"), ("a -> a", "to itself"), ("lane X\nlane Y\na: [b]", "Lane “X”"), ("a -> b\nstyle\na: { red }", "not here yet")):
            found = draw(code)
            self.assertEqual(len(found["problems"]), 1, code)
            self.assertIn(words, found["problems"][0])
            self.assertTrue(found["nodes"])

    def test_nothing_at_all(self):
        self.assertEqual(draw("\n# only a remark\n")["nodes"], [])

    def test_the_page_has_a_hue_for_every_colour(self):
        hues = (Path(__file__).resolve().parents[2] / "components/QyHues.qml").read_text(encoding="utf-8")
        named = re.search(r"var named: \(\{(.*?)\}\)", hues)[1]
        self.assertEqual(tuple(re.findall(r"(\w+):", named)), soul_reading.colours.NAMES)


class Places(unittest.TestCase):
    def test_columns_are_the_order(self):
        self.assertEqual(grid(draw("a -> b -> c")), [["a", "b", "c"]])

    def test_an_arrow_back_does_not_push(self):
        self.assertEqual(grid(draw("a -> b -> c -> a")), [["a", "b", "c"]])

    def test_simmer_longer_hangs_under_its_question(self):
        found = draw("soft: {Soft?}\na -> soft -yes-> c\nsoft -no-> longer -> soft")
        self.assertEqual(grid(found), [["a", "soft", "c"], [".", "longer", "."]])

    def test_what_is_added_while_it_runs_makes_it_longer(self):
        found = draw("beef -> stew -> done\nbeef -> onion\nonion ~> stew\nsalt ~> stew")
        stew = nodes(found)["stew"]
        self.assertEqual((stew["col"], stew["span"], nodes(found)["done"]["col"]), (1, 3, 4))
        self.assertEqual([edge["slot"] for edge in found["edges"] if edge["while"]], [2, 3])

    def test_no_arrow_goes_through_a_box(self):
        found = draw("a -> b -> c -> d\na -> d\nb -> d")
        spots = {(node["row"], node["col"]) for node in found["nodes"]}
        self.assertEqual(len(spots), 4)
        self.assertGreater(len(grid(found)), 1)

    def test_lanes_keep_their_rows(self):
        found = draw(LANES)
        self.assertEqual(grid(found), [["form", ".", ".", "bad"], [".", "check", "ok", "."]])
        self.assertEqual([(lane["row"], lane["rows"]) for lane in found["lanes"]], [(0, 1), (1, 1)])

    def test_twenty_five_elements_are_quick(self):
        code = "\n".join(f"n{at} -> n{at * 2 + 1}\nn{at} -> n{at * 2 + 2}\nn{at} -> n{min(24, at * 3 + 5)}" for at in range(12))
        start = time.perf_counter()
        found = draw(code)
        self.assertEqual(len(found["nodes"]), 25)
        self.assertLess(time.perf_counter() - start, 3)


class YourWord(unittest.TestCase):
    def test_one_element_moves_and_the_others_stay(self):
        found = draw(LANES + "bad: { above ok }")
        self.assertEqual(grid(found), [["form", ".", "bad"], [".", "check", "ok"]])
        self.assertEqual(grid(draw(LANES + "\nplace\nbad: above ok")), grid(found))

    def test_somebody_makes_room(self):
        line = "a -> b -> c\n"
        self.assertEqual(grid(draw(line + "c: { below a }")), [["a", "b"], ["c", "."]])
        self.assertEqual(grid(draw(line + "c: { above a }")), [["c", "."], ["a", "b"]])
        self.assertEqual(grid(draw(line + "c: { right of a }")), [["a", "c", "b"]])
        self.assertEqual(grid(draw(line + "c: { left of a }")), [["c", "a", "b"]])

    def test_a_lane_is_not_left(self):
        found = draw(LANES + "bad: { below ok }")
        self.assertIn("lane “Browser” is above lane “Server”", found["problems"][0])
        self.assertEqual(grid(found), grid(draw(LANES)))

    def test_the_grid_is_what_you_get(self):
        drawn = "form . bad .\n. check . ok"
        found = draw(LANES + "\nplace\n" + drawn)
        self.assertEqual(grid(found), [line.split() for line in drawn.split("\n")])
        self.assertEqual(found["problems"], [])

    def test_a_name_twice_is_a_longer_element(self):
        found = draw("onion ~> stew\n\nplace\nonion . .\nstew stew stew")
        self.assertEqual((nodes(found)["stew"]["span"], found["edges"][0]["slot"]), (3, 1))

    def test_a_grid_that_cannot_be_says_why(self):
        for drawn, words in (("form check\n. ok", "two lanes"), ("form .\n. ok\nbad .", "not together"), ("form . form", "more than one place"), ("x y", "names no element")):
            found = draw(LANES + "\nplace\n" + drawn)
            self.assertIn(words, found["problems"][-1])
            self.assertEqual(grid(found), grid(draw(LANES)))

    def test_what_the_grid_forgets_stands_below(self):
        found = draw("a -> b -> c\n\nplace\na b")
        self.assertEqual(grid(found), [["a", "b"], ["c", "."]])
        self.assertIn("so below it: c", found["problems"][0])


class Files(unittest.TestCase):
    def test_every_block_has_the_heading_above_it(self):
        source = "# One <!-- map: red -->\n```bymysoul\na -> b\n```\n## Two\n~~~ bymysoul\nc\n~~~\n```sql\n# no\n```\n"
        self.assertEqual(bymysoul.blocks(source), [("One", 1, "a -> b"), ("Two", 5, "c")])

    def test_a_logseq_bullet(self):
        self.assertEqual(bymysoul.blocks("- ## Steps\n\t- ```bymysoul\n\t  lane A\n\t  a -> b\n\t  ```"), [("Steps", 1, "lane A\na -> b")])

    def test_an_example_of_a_block_is_not_a_block(self):
        self.assertEqual(bymysoul.blocks("````markdown\n```bymysoul\na -> b\n```\n````"), [])


if __name__ == "__main__":
    unittest.main()
