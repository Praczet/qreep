#!/usr/bin/env python3
"""Tests for the bymyheart tool. Made-up texts, a throwaway folder, no real voice."""

import datetime
import http.server
import importlib.machinery
import importlib.util
import json
import os
import subprocess
import sys
import tempfile
import threading
import unittest
from pathlib import Path

sys.dont_write_bytecode = True
TOOL = Path(__file__).with_name("bymyheart")
loader = importlib.machinery.SourceFileLoader("bymyheart", str(TOOL))
tool = importlib.util.module_from_spec(importlib.util.spec_from_loader("bymyheart", loader))
loader.exec_module(tool)
import logseq  # noqa: E402  (the tool knows where tools/common is)


class Sentences(unittest.TestCase):
    def test_splits_at_the_end_of_a_sentence(self):
        self.assertEqual(tool.sentences("The tea is cold. Who made this tea? I did not…"), ["The tea is cold.", "Who made this tea?", "I did not…"])

    def test_a_shout_stays_with_its_sentence(self):
        self.assertEqual(tool.sentences("Turtles! do not run for the bus. It will wait. Always!"), ["Turtles! do not run for the bus.", "It will wait. Always!"])

    def test_abbreviations_and_quotes(self):
        self.assertEqual(tool.sentences("I met Mr. Brown at noon. “He was late.” Then he left us."), ["I met Mr. Brown at noon.", "“He was late.”", "Then he left us."])

    def test_nothing_is_lost(self):
        text = "Go! Run now, all of you! Why? Because - well - it is late… In you! You, the cooks, have soup."
        self.assertEqual(" ".join(tool.sentences(text)), text)

    def test_one_word_is_still_a_text(self):
        self.assertEqual(tool.sentences("Soup!"), ["Soup!"])


class Reading(unittest.TestCase):
    def test_blank_lines_make_passages_and_verse_keeps_its_lines(self):
        self.assertEqual(tool.passages_from("one\r\n two\n\n\n  three  four \n"), ["one\ntwo", "three four"])

    def test_a_poem_goes_line_by_line_and_prose_by_sentence(self):
        self.assertEqual(tool.steps("The kettle sings,\nand so do I. Badly."), ["The kettle sings,", "and so do I. Badly."])
        self.assertEqual(tool.steps("The kettle sings low. So do I, badly."), ["The kettle sings low.", "So do I, badly."])

    def test_words_are_bare_and_come_once(self):
        self.assertEqual(tool.words({"passages": ["Tea - “tea!” I don’t", "goose-step, I"]}), ["tea", "I", "don’t", "goose-step"])

    def test_logseq_heading_and_italic_note_are_not_learned(self):
        page = "title:: x\n\n- Speech\n\t- The first part. More.\n\t- The second *part*.\n\t- *Copyright somebody*\n"
        self.assertEqual(tool.from_logseq(page), (["The first part. More.", "The second *part*."], "Copyright somebody"))

    def test_logseq_flat_page(self):
        self.assertEqual(tool.from_logseq("- One line.\n- Two lines.\n"), (["One line.", "Two lines."], ""))

    def test_say_changes_whole_words_only(self):
        self.assertEqual(tool.spoken({"say": {"Ann": "Anne"}}, "Ann met  Anna."), "Anne met Anna.")
        # A clicked word is asked for in small letters.
        self.assertEqual(tool.spoken({"say": {"Ann": "Anne"}}, "ann"), "Anne")


class Files(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)
        self.env = {**os.environ, "QREEP_BYMYHEART_ROOT": self.folder.name, "PATH": f"{self.folder.name}/bin:{os.environ['PATH']}"}

    def call(self, *args, text="", code=0):
        done = subprocess.run([sys.executable, str(TOOL), *args], input=text, capture_output=True, text=True, env=self.env)
        self.assertEqual(done.returncode, code, done.stderr)
        return done

    def test_add_list_show_and_change_voice(self):
        self.assertEqual(json.loads(self.call("add", "--title", "Élan & Tea", text="The tea is cold.\n\nIt was warm once.").stdout), {"slug": "elan-tea"})
        row = json.loads(self.call("list").stdout)["texts"][0]
        self.assertEqual((row["title"], row["passages"], row["spoken"], row["sentences"], row["voice"]), ("Élan & Tea", 2, 0, 2, "charles"))
        self.assertEqual(json.loads(self.call("set", "elan-tea", "--voice", "anna").stdout)["voice"], "anna")
        self.assertEqual(json.loads(self.call("set", "elan-tea", "--accent", "en-us").stdout)["voice"], "george")
        self.assertIn("does not speak American", self.call("set", "elan-tea", "--voice", "anna", code=1).stderr)

    def test_a_second_text_never_replaces_the_first(self):
        self.call("add", "--title", "Tea", text="The first tea.")
        self.assertIn("already exists", self.call("add", "--title", "Tea", text="The second tea.", code=1).stderr)
        self.assertEqual(json.loads(self.call("show", "tea").stdout)["passages"][0][0]["text"], "The first tea.")

    def test_opening_and_learning_are_remembered(self):
        self.call("add", "--title", "Tea", text="The first tea.")
        self.call("show", "tea")
        self.assertEqual(json.loads(self.call("open", "tea").stdout)["opened"], 1)
        self.assertEqual(json.loads(self.call("open", "tea").stdout)["opened"], 2)
        self.assertRegex(json.loads(self.call("learned", "tea", "yes").stdout)["learned"], r"^\d{4}-\d\d-\d\d$")
        row = json.loads(self.call("list").stdout)["texts"][0]
        self.assertEqual((row["opened"], bool(row["learned"])), (2, True))
        self.assertEqual(json.loads(self.call("learned", "tea", "no").stdout)["learned"], "")
        self.assertIn("no text", self.call("open", "nothing", code=1).stderr)
        self.assertNotIn("nothing", Path(self.folder.name, "progress.json").read_text())

    def test_a_broken_file_does_not_hide_the_others(self):
        self.call("add", "--title", "Tea", text="The first tea.")
        Path(self.folder.name, "texts/broken.json").write_text("{")
        rows = json.loads(self.call("list").stdout)["texts"]
        self.assertIn("not valid JSON", rows[0]["problem"])
        self.assertEqual(rows[1]["title"], "Tea")

    def test_names_cannot_leave_the_folder(self):
        self.assertIn("not a text name", self.call("show", "../secret", code=1).stderr)

    def fake_lector(self, body):
        """A pocket-tts whose Python is a script: it gets the order and answers."""
        folder = Path(self.folder.name, "bin")
        folder.mkdir()
        python = folder / "python"
        python.write_text(f"#!{sys.executable}\nimport json, os, sys\norder = json.load(sys.stdin)\n{body}")
        python.chmod(0o755)
        Path(folder, "pocket-tts").write_text(f"#!{python}\n")
        Path(folder, "pocket-tts").chmod(0o755)

    def test_speak_makes_only_what_is_missing(self):
        self.fake_lector(
            "for job in order['jobs']:\n"
            "    os.makedirs(os.path.dirname(job['path']), exist_ok=True)\n"
            "    open(job['path'], 'w').write(job['text'])\n"
            "    print('made ' + job['path'], flush=True)\n"
        )
        self.call("add", "--title", "Tea", text="The tea is cold. The tea is cold. It was warm once.")
        sample = [json.loads(line) for line in self.call("speak", "tea", "--sample").stdout.splitlines()]
        self.assertEqual([(line["done"], line["total"]) for line in sample], [(0, 1), (1, 1)])
        rest = [json.loads(line) for line in self.call("speak", "tea").stdout.splitlines()]
        self.assertEqual([(line["done"], line["total"]) for line in rest], [(1, 2), (2, 2)])
        shown = json.loads(self.call("show", "tea").stdout)
        self.assertEqual((shown["spoken"], shown["sentences"]), (3, 3))
        self.assertEqual(Path(shown["titleAudio"]).read_text(), "Tea")
        # Words are ready too, so asking for one starts no lector.
        Path(self.folder.name, "bin/python").write_text("#!/bin/false\n")
        word = json.loads(self.call("word", "tea", "Cold.").stdout.splitlines()[-1])
        self.assertEqual(Path(word["audio"]).read_text(), "cold")
        self.assertEqual(Path(shown["passages"][0][2]["audio"]).read_text(), "It was warm once.")

    def test_a_meaning_is_guessed_then_settled_and_kept(self):
        bin_folder = Path(self.folder.name, "bin")
        bin_folder.mkdir(exist_ok=True)
        entry = '\nlie\n     n : a statement that is not true [syn: {fib}]\n\nlie\n     v 1: be in a place; "it lies there"\n     2: say what is not true; "do not\n        lie"'
        fake = bin_folder / "sdcv"
        fake.write_text("#!/usr/bin/env python3\nimport json, sys\nprint(json.dumps([{'dict': 'WordNet', 'word': 'lie', 'definition': " + repr(entry) + "}] if sys.argv[-1] == 'lie' else []))\n")
        fake.chmod(0o755)
        self.call("add", "--title", "Fibs", text="But they lie! The tea is cold.")
        asked = []

        class Ollama(http.server.BaseHTTPRequestHandler):
            def do_POST(self):
                asked.append(json.loads(self.rfile.read(int(self.headers["Content-Length"]))))
                body = json.dumps({"message": {"content": '{"meaning": 3}'}}).encode()
                self.send_response(200)
                self.send_header("Content-Length", str(len(body)))
                self.end_headers()
                self.wfile.write(body)

            def log_message(self, *_):
                pass

        server = http.server.HTTPServer(("127.0.0.1", 0), Ollama)
        threading.Thread(target=server.serve_forever, daemon=True).start()
        self.addCleanup(server.server_close)
        self.addCleanup(server.shutdown)

        def ask(place, port=server.server_port):
            env = os.environ | {"QREEP_BYMYHEART_ROOT": self.folder.name, "PATH": f"{bin_folder}:{os.environ['PATH']}", "QREEP_BYMYHEART_OLLAMA": f"http://127.0.0.1:{port}"}
            done = subprocess.run([sys.executable, str(TOOL), "meaning", "fibs", str(place), "But they lie!"], capture_output=True, text=True, env=env, timeout=20)
            self.assertEqual(done.returncode, 0, done.stderr)
            return [json.loads(line) for line in done.stdout.splitlines()]

        # Nobody there to choose: the guess stands, and is not kept.
        first, last = ask(2, port=1)
        self.assertEqual((first["meaning"], first["settled"]), ({"pos": "verb", "text": "be in a place"}, False))
        self.assertEqual((last["meaning"], last["settled"]), (first["meaning"], True))
        self.assertFalse(Path(self.folder.name, "meanings").exists())
        self.assertEqual(ask(2)[-1]["meaning"], {"pos": "verb", "text": "say what is not true"})
        self.assertEqual(ask(2), [{"word": "lie", "meaning": {"pos": "verb", "text": "say what is not true"}, "settled": True}])
        self.assertEqual(len(asked), 1)
        self.assertEqual(ask(1), [{"word": "they", "meaning": None, "settled": True}])

    def test_a_markdown_file_becomes_passages(self):
        path = Path(self.folder.name, "tea.md")
        path.write_text("---\nx: 1\n---\n# Tea\n\nid:: 7\nrating::\nIt is **very** hot. Do (*not*), drink `it now`.\n\n- one [cup](x)\n  - deep\n\n## Pots\n\n```sh\nboil  2\n\npour\n```\n\n| a | b |\n|---|---|\n| 1 | 2 |\n")
        page = json.loads(self.call("page", str(path)).stdout)
        self.assertEqual((page["title"], page["reading"], page["sections"], len(page["passages"])), ("Tea", True, [1], 2))
        first, second = page["passages"]
        self.assertEqual([step["text"] for step in first], ["It is very hot.", "Do (not), drink it now.", "• one cup", "• deep"])
        self.assertEqual(first[0]["styles"], ["", "", "b", ""])
        self.assertEqual(first[1]["styles"], ["", "i", "", "c", "c"])
        self.assertEqual([step["level"] for step in first[2:]], [0, 1])
        self.assertEqual([step["text"] for step in second[:4]], ["Pots", "boil  2", "", "pour"])
        self.assertTrue(all(step["silent"] for step in second[1:]))
        self.assertIn("<k>boil</k>", second[1]["html"])
        self.assertEqual([(step["text"], step["cells"], step.get("head", False)) for step in second[4:]], [("a  b", ["a", "b"], True), ("1  2", ["1", "2"], False)])
        self.assertFalse(Path(self.folder.name, "progress.json").exists())
        self.assertIn("no file", self.call("page", "/nowhere/x.md", code=1).stderr)

    def test_a_book_has_its_cover_and_facts_beside_the_title(self):
        graph = Path(self.folder.name).resolve()
        for name in ("pages", "assets"):
            (graph / name).mkdir()
        (graph / "assets/p.jpg").touch()
        path = graph / "pages/P.md"
        path.write_text("type:: book\ntitle:: Paladin\nauthor:: [[Lois]]\nstatus:: in-progress\nrating::\ncover:: ![c](../assets/p.jpg)\n\n- ## A\n\t- One.\n")
        page = json.loads(self.call("page", str(path)).stdout)
        self.assertEqual((page["title"], page["author"]), ("Paladin", "Lois · reading now"))
        self.assertEqual(page["pictures"][0]["path"], str(graph / "assets/p.jpg"))
        self.assertEqual([step["text"] for step in page["passages"][0]], ["A", "• One."])

    def test_a_recipe_has_its_photo_and_facts_and_no_data(self):
        graph = Path(self.folder.name).resolve()
        for name in ("pages", "assets/recipes"):
            (graph / name).mkdir(parents=True)
        (graph / "assets/recipes/t.jpg").touch()
        path = graph / "pages/Tea.md"
        path.write_text("type:: recipe\ntitle:: Tea\nmealtime:: breakfast\nserves:: 2\ntime:: 1 h\nhands-on:: 5 min\nauthor:: Ann\ncover:: ![c](../assets/recipes/t.jpg)\n\n"
                        "- ## Steps\n\t- Boil it.\n- ## About\n  taste:: sweet\n  cuisine:: British\n  effort:: easy\n")
        page = json.loads(self.call("page", str(path)).stdout)
        self.assertEqual((page["title"], page["author"]), ("Tea", "1 h, 5 min of it you · serves 2 · breakfast · easy · sweet · British · Ann"))
        self.assertEqual(page["pictures"][0]["path"], str(graph / "assets/recipes/t.jpg"))
        self.assertEqual([step["text"] for passage in page["passages"] for step in passage], ["Steps", "• Boil it."])

    def test_tasks_of_logseq_and_of_markdown_are_the_same(self):
        path = Path(self.folder.name, "x.md")
        path.write_text("# T\n\n## TODO\n\n- TODO Call the house at home. And then write them a letter.\n  SCHEDULED: <2027-01-04 Mon>\n- [ ] d\n- [x] e\n- DOING f\n\t- CANCELED g\n- DONE\n- x\n")
        steps = json.loads(self.call("page", str(path)).stdout)["passages"][0]
        self.assertEqual([(step["text"], step.get("state")) for step in steps],
                         [("TODO", None), ("☐ Call the house at home.", "todo"), ("And then write them a letter.", "todo"), ("☐ d", "todo"), ("☐ e", "done"), ("☐ f", "doing"),
                          ("☐ g", "canceled"), ("• DONE", None), ("• x", None)])

    def test_a_journal_page_is_a_day(self):
        folder = Path(self.folder.name, "journals")
        folder.mkdir()
        path = folder / "2026_12_31.md"
        path.write_text("- Quiet.\n\t- tea\n- TODO sleep\n")
        self.env["QREEP_JOURNAL"] = str(folder)
        page = json.loads(self.call("page", str(path)).stdout)
        self.assertEqual((page["title"], page["day"]["day"], page["day"]["weekday"]), ("Thursday, 31 December 2026", "31", "Thursday"))
        self.assertTrue(page["author"].startswith("December 2026 · week 53"))
        self.assertEqual([(step["text"], step["kind"]) for step in page["passages"][0]], [("Quiet.", ""), ("• tea", "item"), ("☐ sleep", "item")])
        # The same name somewhere else is a file.
        other = Path(self.folder.name, "2026_12_31.md")
        other.write_text("- Quiet.\n")
        page = json.loads(self.call("page", str(other)).stdout)
        self.assertEqual((page["title"], page["day"], page["passages"][0][0]["text"]), ("2026_12_31", None, "• Quiet."))

    def test_how_long_ago_a_day_was(self):
        today = datetime.date(2027, 1, 1)
        said = [logseq.ago(datetime.date(*day), today) for day in ((2027, 1, 1), (2026, 12, 31), (2026, 12, 28), (2026, 12, 20), (2026, 1, 1), (2024, 1, 1), (2027, 1, 2))]
        self.assertEqual(said, ["today", "yesterday", "4 days ago", "", "a year ago today", "3 years ago today", "tomorrow"])

    def test_pictures_go_with_the_words_before_them(self):
        path = Path(self.folder.name, "tea.md")
        Path(self.folder.name, "a.png").touch()
        path.write_text("# Tea\n\n![top](a.png)\n\nIt is hot. Very.\n\n![cup](a.png)\n\n- ![](a.png)\n- one\n\n```\nboil\n```\n\n![pot](gone.png)\n")
        page = json.loads(self.call("page", str(path)).stdout)
        steps = page["passages"][0]
        self.assertEqual([step["text"] for step in steps], ["It is hot. Very.", "• one", "boil"])
        self.assertEqual([[picture["alt"] for picture in step.get("pictures", [])] for step in steps], [["top", "cup", ""], [], ["pot"]])
        self.assertIn("gone.png", steps[2]["pictures"][0]["note"])
        path.write_text("# Tea\n\n![only this](a.png)\n")
        self.assertEqual(json.loads(self.call("page", str(path)).stdout)["passages"][0][0]["text"], "only this")

    def test_nothing_of_a_file_is_lost_and_no_passage_is_endless(self):
        path = Path(self.folder.name, "long.md")
        path.write_text("\n\n".join(f"## Part {n}\n\n" + " ".join(f"Cup {n} of {m} is a long way from the pot." for m in range(60)) for n in range(4)))
        page = json.loads(self.call("page", str(path)).stdout)
        said = [step["text"] for steps in page["passages"] for step in steps]
        self.assertEqual(sum(text.startswith("Cup") for text in said), 240)
        self.assertTrue(all(sum(len(step["text"]) for step in steps) < 1300 for steps in page["passages"]))
        self.assertTrue(all(steps[-1]["kind"] != "heading" for steps in page["passages"]))
        self.assertEqual([page["passages"][at][0]["text"] for at in page["sections"]], ["Part 0", "Part 1", "Part 2", "Part 3"])

    def test_code_stays_in_one_piece(self):
        path = Path(self.folder.name, "code.md")

        def pieces(before, lines):
            path.write_text(f"{before}\n\n```\n" + "\n".join(f"line {n}" for n in range(lines)) + "\n```\n\nAfter.\n")
            passages = json.loads(self.call("page", str(path)).stdout)["passages"]
            self.assertEqual(sum(step["text"].startswith("line") for steps in passages for step in steps), lines)
            return [count for count in (sum(step["text"].startswith("line") for step in steps) for steps in passages) if count]

        talk = " ".join("This cup is a long way from the pot." for _ in range(20))
        self.assertEqual(pieces("# T\n\n## Beef goulash", 17), [17])
        self.assertEqual(pieces("# T\n\n## Login", 24), [24])
        self.assertEqual(pieces(f"# T\n\n{talk}", 10), [10])
        for lines in range(30, 60):
            found = pieces("# T\n\n## Long", lines)
            self.assertGreaterEqual(len(found), 2)
            self.assertGreaterEqual(min(found), 4)
            self.assertLessEqual(max(found), 30)

    def test_a_table_has_its_cells(self):
        path = Path(self.folder.name, "table.md")
        path.write_text("| You write | It costs |\n|---|--:|\n| `a -> b` or **[x]** | 2 < 3 |\n| longest word | |\n\n| | |\n|---|---|\n| no | head |\n")
        rows = json.loads(self.call("page", str(path)).stdout)["passages"][0]
        self.assertEqual(rows[1]["cells"], ["<c>a -&gt; b</c> or <b>[x]</b>", "2 &lt; 3"])
        self.assertEqual(rows[1]["text"], "a -> b or [x]  2 < 3")
        self.assertEqual(rows[0]["columns"], [{"letters": 13, "word": 7, "align": ""}, {"letters": 8, "word": 5, "align": "right"}])
        self.assertEqual([step["start"] for step in rows], [True, False, False, True])
        self.assertNotIn("head", rows[3])

    def test_a_diagram_hangs_on_its_code(self):
        path = Path(self.folder.name, "my tea.md")
        Path(self.folder.name, "a.png").touch()
        path.write_text("```bymysoul\nBoil -> Pour\n```\n\n![cup](a.png)\n\n## Tea\n\n```bymysoul\nBoil\n-> x\n```\n\n```bymysoul\n# later\n```\n")
        steps = [step for steps in json.loads(self.call("page", str(path)).stdout)["passages"] for step in steps]
        self.assertEqual([step["diagram"]["title"] for step in steps if "diagram" in step], ["my tea", "Tea"])
        self.assertEqual(len(steps[0]["diagram"]["nodes"]), 2)
        # The picture after it keeps a place of its own.
        self.assertEqual((steps[1]["text"], "pictures" in steps[0], len(steps[1]["pictures"])), ("cup", False, 1))

    def test_the_command_sends_the_whole_path(self):
        script = TOOL.parents[2] / "scripts" / "bymyheart_v0.0.1"
        folder = Path(self.folder.name)
        fake = folder / "quickshell"
        fake.write_text(f'#!/bin/sh\nprintf "%s\\n" "$@" > "{folder}/said"\n[ ! -e "{folder}/down" ]\n')
        fake.chmod(0o755)
        (folder / "my tea.md").write_text("Tea.")

        def run(*args):
            return subprocess.run([str(script), *args], cwd=folder, capture_output=True, text=True, env=os.environ | {"PATH": f"{folder}:{os.environ['PATH']}"})

        self.assertEqual(run("my tea.md").returncode, 0)
        self.assertEqual((folder / "said").read_text().splitlines()[-2:], ["read", str((folder / "my tea.md").resolve())])
        self.assertEqual(run().returncode, 0)
        self.assertEqual((folder / "said").read_text().splitlines()[-1], "showMe")
        self.assertIn("no file", run("gone.md").stderr)
        (folder / "down").touch()
        self.assertIn("did not answer", run("my tea.md").stderr)

    def test_a_word_in_a_file_is_only_written(self):
        answers = self.call("word", "/any/file.md", "--silent", "--", "Tea").stdout.splitlines()
        self.assertEqual([json.loads(line)["audio"] for line in answers], [""])

    def test_a_failing_lector_is_reported(self):
        self.fake_lector("sys.exit('out of breath')\n")
        self.call("add", "--title", "Tea", text="The tea is cold.")
        self.assertIn("The lector stopped: out of breath", self.call("speak", "tea", code=1).stderr)


class Trim(unittest.TestCase):
    """Real ffmpeg, made-up sound: 16-bit samples at 24 kHz."""

    def setUp(self):
        sys.path.insert(0, str(TOOL.parent))
        self.addCleanup(sys.path.remove, str(TOOL.parent))
        import lector
        self.lector = lector

    def sound(self, level, seconds):
        wave = [level if (index // 40) % 2 else -level for index in range(int(24000 * seconds))]
        return b"".join(sample.to_bytes(2, "little", signed=True) for sample in wave)

    def test_silence_around_a_word_goes(self):
        kept = self.lector.trimmed(24000, bytes(48000) + self.sound(9000, 0.5) + bytes(48000))
        self.assertAlmostEqual(len(kept) / 48000, 0.6, delta=0.1)

    def test_a_word_too_quiet_for_the_trim_survives(self):
        quiet = self.sound(60, 0.5)
        self.assertEqual(self.lector.trimmed(24000, quiet), quiet)


if __name__ == "__main__":
    unittest.main()
