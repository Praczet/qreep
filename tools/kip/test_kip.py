#!/usr/bin/env python3
"""Run with: python3 tools/kip/test_kip.py"""
from datetime import datetime
import importlib.machinery
import importlib.util
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

KIP = Path(__file__).with_name("kip")


def load_kip():
    sys.dont_write_bytecode = True
    loader = importlib.machinery.SourceFileLoader("kip", str(KIP))
    module = importlib.util.module_from_spec(importlib.util.spec_from_loader("kip", loader))
    loader.exec_module(module)
    return module


class KipDayTests(unittest.TestCase):
    def test_days(self):
        kip = load_kip()
        thursday = datetime(2026, 12, 31, 12, 0)
        cases = {"today": "2026-12-31 Thu", "tomorrow": "2027-01-01 Fri", "monday": "2027-01-04 Mon", "Mon 9:00": "2027-01-04 Mon 09:00",
                 "thursday": "2027-01-07 Thu", "2027-01-04": "2027-01-04 Mon"}
        for given, expected in cases.items():
            with self.subTest(given):
                self.assertEqual(kip.parse_day(given, thursday), expected)
        for wrong in ("2026-12-30", "someday", "monday 25:00", "2027-02-31", ""):
            with self.subTest(wrong), self.assertRaises(kip.KipError):
                kip.parse_day(wrong, thursday)


class KipAddTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.base = Path(temp.name)
        self.graph = self.base / "graph"
        for name in ("journals", "pages", "logseq"):
            (self.graph / name).mkdir(parents=True)

    def run_kip(self, *args, **env):
        return subprocess.run(
            [str(KIP), *args],
            capture_output=True,
            text=True,
            env={**os.environ, "KIP_LOGSEQ_DIR": str(self.graph), **env},
        )

    def journal(self):
        return "".join(path.read_text() for path in (self.graph / "journals").iterdir())

    @unittest.skipUnless(shutil.which("lsq"), "lsq is not installed")
    def test_add_writes_one_tagged_line_through_lsq(self):
        result = self.run_kip("add", "qsv:", "process", "CSV")

        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.journal(), "- qsv: process CSV #kip\n")
        self.assertIn("qsv: process CSV #kip", result.stdout)

    @unittest.skipUnless(shutil.which("lsq"), "lsq is not installed")
    def test_add_keeps_earlier_notes_and_writes_properties(self):
        self.run_kip("add", "first")
        result = self.run_kip("add", "qsv: process CSV", "--example", "qsv stats --everything a.csv")

        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(
            self.journal(),
            "- first #kip\n"
            "- qsv: process CSV #kip\n"
            "  example:: qsv stats --everything a.csv\n",
        )

    @unittest.skipUnless(shutil.which("lsq"), "lsq is not installed")
    def test_each_command_writes_its_own_tag_through_lsq(self):
        for args in (("plain", "text"), ("try", "qsv"), ("idea", "mox", "shortcuts")):
            self.assertEqual(self.run_kip(*args).returncode, 0)

        self.assertEqual(self.journal(), "- plain text #kip\n- qsv #kip/try\n- mox shortcuts #kip/idea\n")

    @unittest.skipUnless(shutil.which("lsq"), "lsq is not installed")
    def test_todo_writes_a_plain_logseq_task_without_a_tag(self):
        self.assertEqual(self.run_kip("todo", "renew", "the", "domain").returncode, 0)
        self.assertEqual(self.journal(), "- TODO renew the domain\n")

    def test_todo_marker_is_not_doubled_and_example_works(self):
        self.assertEqual(self.run_kip("todo", "TODO renew", "--dry-run").stdout, "- TODO renew\n")
        self.assertEqual(
            self.run_kip("todo", "renew", "--example", "x y", "--dry-run").stdout,
            "- TODO renew\n  example:: x y\n",
        )

    def test_todo_on_a_day(self):
        result = self.run_kip("todo", "renew", "--on", "2099-01-05", "--example", "x", "--dry-run")
        self.assertEqual(result.stdout, "- TODO renew\n  SCHEDULED: <2099-01-05 Mon>\n  example:: x\n")
        self.assertEqual(self.run_kip("todo", "renew", "--on", "someday").returncode, 1)
        self.assertEqual(self.run_kip("try", "renew", "--on", "monday").returncode, 2)
        self.assertEqual(self.journal(), "")

    def test_todo_needs_text(self):
        self.assertEqual(self.run_kip("todo").returncode, 2)
        self.assertEqual(self.run_kip("todo", "  ").returncode, 1)
        self.assertEqual(self.journal(), "")

    def test_plain_text_means_add_however_it_starts(self):
        cases = {
            ("qsv", "--dry-run"): "- qsv #kip\n",
            ("--dry-run", "qsv"): "- qsv #kip\n",
            ("--example", "x y", "qsv", "--dry-run"): "- qsv #kip\n  example:: x y\n",
            ("add", "try this later", "--dry-run"): "- try this later #kip\n",
        }
        for args, expected in cases.items():
            with self.subTest(args):
                self.assertEqual(self.run_kip(*args).stdout, expected)

    def test_kip_tags_are_not_repeated(self):
        cases = {
            ("try", "qsv #kip/try", "--dry-run"): "- qsv #kip/try\n",
            ("idea", "x #kip/idea y", "--dry-run"): "- x #kip/idea y\n",
            ("x #kip/try", "--dry-run"): "- x #kip/try\n",
            ("try", "x #kip", "--dry-run"): "- x #kip #kip/try\n",
        }
        for args, expected in cases.items():
            with self.subTest(args):
                self.assertEqual(self.run_kip(*args).stdout, expected)

    def test_commands_need_text(self):
        for args in ((), ("try",), ("idea",), ("add",)):
            with self.subTest(args):
                result = self.run_kip(*args)
                self.assertEqual(result.returncode, 2)
                self.assertEqual(result.stdout, "")
        self.assertEqual(self.journal(), "")

    def test_removed_flags_are_rejected_not_saved_as_text(self):
        for flag in ("--type", "--try"):
            with self.subTest(flag):
                self.assertEqual(self.run_kip("qsv", flag, "tool").returncode, 2)
        self.assertEqual(self.journal(), "")

    def test_existing_tag_is_not_repeated(self):
        result = self.run_kip("add", "qsv #kip csv", "--dry-run")
        self.assertEqual(result.stdout, "- qsv #kip csv\n")

    def test_similar_tag_still_gets_the_real_tag(self):
        result = self.run_kip("add", "about #kipling", "--dry-run")
        self.assertEqual(result.stdout, "- about #kipling #kip\n")

    def test_leading_bullet_is_not_doubled(self):
        result = self.run_kip("add", "- qsv", "--dry-run")
        self.assertEqual(result.stdout, "- qsv #kip\n")

    def test_dry_run_saves_nothing(self):
        result = self.run_kip("add", "qsv", "--dry-run")
        self.assertEqual(result.returncode, 0)
        self.assertEqual(self.journal(), "")

    def test_invalid_notes_are_rejected_and_save_nothing(self):
        cases = {
            "empty": ("add", "   "),
            "only a bullet": ("add", "- "),
            "property": ("add", "type:: tool"),
            "multi-line note": ("add", "one\ntwo"),
            "multi-line example": ("add", "qsv", "--example", "one\ntwo"),
            "empty example": ("add", "qsv", "--example", " "),
        }
        for label, args in cases.items():
            with self.subTest(label):
                result = self.run_kip(*args)
                self.assertEqual(result.returncode, 1)
                self.assertTrue(result.stderr.startswith("kip: "), result.stderr)
                self.assertEqual(result.stdout, "")
        self.assertEqual(self.journal(), "")

    def test_missing_lsq_says_nothing_was_saved(self):
        result = self.run_kip("add", "qsv", KIP_LSQ=str(self.base / "missing"))
        self.assertEqual(result.returncode, 1)
        self.assertIn("Nothing was saved", result.stderr)

    def run_kip_without_lsq_on_path(self, *args):
        home = self.base / "home"
        bare = self.base / "bare-bin"
        bare.mkdir()
        (bare / "python3").symlink_to(sys.executable)
        env = {key: value for key, value in os.environ.items() if key != "KIP_LSQ"}
        env.update({"HOME": str(home), "PATH": str(bare), "KIP_LOGSEQ_DIR": str(self.graph)})
        return subprocess.run([str(KIP), *args], capture_output=True, text=True, env=env), home

    def test_lsq_is_found_in_go_bin_without_a_login_path(self):
        (self.base / "home" / "go" / "bin").mkdir(parents=True)
        log = self.base / "lsq-args"
        fake = self.base / "home" / "go" / "bin" / "lsq"
        fake.write_text(f"#!/bin/sh\nprintf '%s\\n' \"$@\" > '{log}'\n")
        fake.chmod(0o755)

        result, _ = self.run_kip_without_lsq_on_path("todo", "renew")

        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("TODO renew", log.read_text())

    def test_lsq_found_nowhere_still_says_nothing_was_saved(self):
        (self.base / "home").mkdir()
        result, _ = self.run_kip_without_lsq_on_path("todo", "renew")
        self.assertEqual(result.returncode, 1)
        self.assertIn("Nothing was saved", result.stderr)

    def test_lsq_failure_says_nothing_was_saved(self):
        fake = self.base / "fake-lsq"
        fake.write_text("#!/bin/sh\necho 'graph is on holiday' >&2\nexit 3\n")
        fake.chmod(0o755)

        result = self.run_kip("add", "qsv", KIP_LSQ=str(fake))

        self.assertEqual(result.returncode, 1)
        self.assertIn("Nothing was saved", result.stderr)
        self.assertIn("graph is on holiday", result.stderr)
        self.assertEqual(result.stdout, "")


class KipListTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.base = Path(temp.name)
        self.graph = self.base / "graph"
        for name in ("journals", "pages"):
            (self.graph / name).mkdir(parents=True)
        self.env = {
            "KIP_LOGSEQ_DIR": str(self.graph),
            "KIP_ZSH_TIPS": str(self.base / "tips.txt"),
            "KIP_HYPRCTL": str(self.fake_hyprctl("[]")),
        }

    def fake_hyprctl(self, output, status=0):
        path = self.base / "fake-hyprctl"
        (self.base / "binds.json").write_text(output)
        path.write_text(f"#!/bin/sh\ncat '{self.base}/binds.json'\nexit {status}\n")
        path.chmod(0o755)
        return path

    def listing(self, *args):
        result = subprocess.run(
            [str(KIP), "list", "--json", *args],
            capture_output=True,
            text=True,
            env={**os.environ, **self.env},
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def source(self, document, source_id):
        return next(source for source in document["sources"] if source["id"] == source_id)

    def test_notes_keep_kind_title_example_and_reference(self):
        (self.graph / "journals" / "2026_11_02.md").write_text(
            "- qsv: process CSV #kip/try\n"
            "  example:: qsv stats file.csv\n"
            "- plain thing #kip\n"
            "- mox shows TODO #kip/idea\n"
            "\t- nested: under a parent #kip\n"
            "- not for kip #kipling\n"
            "- just a journal line\n"
        )

        document = self.listing()

        self.assertEqual(document["schemaVersion"], 1)
        self.assertEqual(document["format"], "kip-items")
        items = document["items"]
        self.assertEqual([item["kind"] for item in items], ["try", "note", "idea", "note"])
        self.assertEqual(items[0]["title"], "qsv")
        self.assertEqual(items[0]["text"], "process CSV")
        self.assertEqual(items[0]["example"], "qsv stats file.csv")
        self.assertEqual(
            items[0]["source"],
            {
                "kind": "logseq",
                "reference": "journals/2026_11_02.md",
                "url": "logseq://graph/graph?page=Nov%202nd%2C%202026",
            },
        )
        self.assertEqual(items[1]["title"], "plain thing")
        self.assertEqual(items[1]["text"], "")

    def test_example_of_the_next_note_is_not_borrowed(self):
        (self.graph / "journals" / "a.md").write_text(
            "- one #kip\n- two #kip\n  example:: for two\n"
        )
        items = self.listing()["items"]
        self.assertEqual([item["example"] for item in items], ["", "for two"])

    def test_tags_inside_code_blocks_are_ignored(self):
        (self.graph / "pages" / "a.md").write_text("- ```bash\n  - echo #kip\n  ```\n- real #kip\n")
        self.assertEqual([item["title"] for item in self.listing()["items"]], ["real"])

    def test_same_note_twice_has_one_stable_id(self):
        (self.graph / "journals" / "a.md").write_text("- qsv: CSV #kip\n")
        (self.graph / "journals" / "b.md").write_text("- QSV: csv #kip/try\n")
        first = self.listing()["items"]
        (self.graph / "journals" / "a.md").unlink()
        second = self.listing()["items"]
        self.assertEqual(len(first), 1)
        self.assertEqual(first[0]["id"], second[0]["id"])

    def test_binds_become_shortcuts_without_mouse_or_switches(self):
        self.env["KIP_HYPRCTL"] = str(self.fake_hyprctl(json.dumps([
            {"modmask": 64, "key": "SPACE", "description": "KIP", "mouse": False},
            {"modmask": 69, "key": "M", "description": "Mox  tip", "mouse": False},
            {"modmask": 64, "key": "mouse:272", "description": "Drag", "mouse": True},
            {"modmask": 0, "key": "switch:Lid Switch", "description": "Lid", "mouse": False},
            {"modmask": 0, "key": "XF86MonBrightnessUp", "description": "Brightness", "mouse": False},
            {"modmask": 64, "key": "xf86audioplay", "description": "Play", "mouse": False},
            {"modmask": 64, "key": "X", "description": "", "mouse": False},
        ])))

        items = self.listing()["items"]

        self.assertEqual([item["title"] for item in items], ["Super + SPACE", "Super + Ctrl + Shift + M"])
        self.assertEqual(items[1]["text"], "Mox tip")
        self.assertEqual(items[1]["kind"], "shortcut")

    def test_zsh_tips_file_is_optional_and_parsed(self):
        document = self.listing()
        self.assertEqual(self.source(document, "zsh")["status"], "missing")

        (self.base / "tips.txt").write_text("# comment|ignored\nCTRL-R|atuin history search\nbroken line\n")
        document = self.listing()

        self.assertEqual(self.source(document, "zsh")["status"], "ok")
        self.assertEqual([(i["kind"], i["title"], i["text"]) for i in document["items"]], [("tip", "CTRL-R", "atuin history search")])

    def test_one_failed_source_does_not_hide_the_others(self):
        (self.graph / "journals" / "a.md").write_text("- real #kip\n")
        self.env["KIP_HYPRCTL"] = str(self.fake_hyprctl("not json"))

        document = self.listing()

        self.assertEqual(self.source(document, "hyprland")["status"], "error")
        self.assertEqual(self.source(document, "logseq")["status"], "ok")
        self.assertEqual(len(document["items"]), 1)

    def test_missing_graph_is_an_error_not_an_empty_list(self):
        self.env["KIP_LOGSEQ_DIR"] = str(self.base / "nope")
        self.assertEqual(self.source(self.listing(), "logseq")["status"], "error")

    def test_every_open_todo_is_listed_including_handwritten_ones(self):
        (self.graph / "journals" / "a.md").write_text(
            "- TODO renew: the domain\n"
            "\t- TODO [#A] call the bank\n"
            "- DONE already finished\n"
            "- TODO\n"
            "- TODOS are not tasks\n"
            "- TODO tagged thing #kip/try\n"
        )
        (self.graph / "pages" / "work.md").write_text("- TODO from a page\n")

        items = self.listing("--kind", "todo")["items"]

        self.assertEqual(
            [(i["title"], i["text"]) for i in items],
            [("renew", "the domain"), ("call the bank", ""), ("tagged thing", ""), ("from a page", "")],
        )
        self.assertEqual(items[3]["source"]["reference"], "pages/work.md")

    def test_todo_dates(self):
        (self.graph / "journals" / "a.md").write_text(
            "- TODO a\n  SCHEDULED: <2027-01-04 Mon>\n  example:: x\n"
            "- TODO b\n  example:: y\n  DEADLINE: <2027-01-05 Tue 9:30 .+1w>\n"
            "- TODO c\n  SCHEDULED: <2027-02-31 Wed>\n"
            "- TODO d\n\t- child\n\t  SCHEDULED: <2027-01-04 Mon>\n"
            "- TODO e\n  SCHEDULED: <2027-01-04 Mon .+1w>\n"
        )
        items = self.listing("todo")["items"]
        self.assertEqual([(i["title"], i["scheduled"], i["deadline"], i["example"]) for i in items],
                         [("a", "2027-01-04", "", "x"), ("b", "", "2027-01-05T09:30", "y"), ("c", "", "", ""), ("d", "", "", ""), ("e", "2027-01-04", "", "")])

    def test_todo_is_understood(self):
        real = self.base / "my tasks.md"
        real.touch()
        target = f"file://{self.base}/my%20tasks.md"
        (self.graph / "journals" / "a.md").write_text(
            f"- TODO EOS: start [ten tasks]({target}) [[Jan 4th, 2027]]\n  SCHEDULED: <2027-01-04 Mon>\n"
            f"- TODO read {self.base}/gone.md by [[Jan 5th, 2027]]\n"
            "- TODO [[Paladin of Souls]]\n- TODO see [site](https://a.b/c)\n- see [site](https://a.b/c) [[x]] #kip\n"
        )
        items = self.listing()["items"]
        self.assertEqual([(i["title"], i["text"]) for i in items],
                         [("EOS", "start ten tasks"), ("read gone.md by Jan 5th, 2027", ""), ("Paladin of Souls", ""), ("see site", ""), ("see [site](https://a.b/c) [[x]]", "")])
        self.assertEqual(items[0]["links"], [{"label": "ten tasks", "target": target, "path": str(real)}])
        self.assertEqual([link["path"] for link in items[1]["links"] + items[3]["links"]], ["", ""])
        self.assertNotIn("links", items[4])
        raw = f"EOS: start [ten tasks]({target}) [[Jan 4th, 2027]]"
        self.assertEqual(items[0]["id"], load_kip().stable_id("logseq", raw))

    def test_the_kind_can_be_a_plain_word(self):
        (self.graph / "journals" / "a.md").write_text("- a thing #kip\n- TODO b thing\n")
        self.assertEqual([i["title"] for i in self.listing("todo")["items"]], ["b thing"])
        self.assertEqual(self.listing("todo"), self.listing("--kind", "todo"))
        result = subprocess.run([str(KIP), "list", "todo", "--json"], capture_output=True, text=True, env={**os.environ, **self.env})
        self.assertEqual(json.loads(result.stdout), self.listing("todo"))

    def test_todo_in_a_code_block_is_not_a_task(self):
        (self.graph / "pages" / "a.md").write_text("- ```md\n  - TODO example\n  ```\n")
        self.assertEqual(self.listing()["items"], [])

    def test_human_list_groups_each_kind(self):
        (self.graph / "journals" / "a.md").write_text("- a thing #kip\n- TODO b thing\n")
        result = subprocess.run(
            [str(KIP), "list"], capture_output=True, text=True, env={**os.environ, **self.env}
        )
        self.assertEqual(result.stdout.splitlines(), ["todo (1)", "  b thing", "note (1)", "  a thing"])

    def url_for(self, folder, name, content="- note #kip\n"):
        (self.graph / folder / name).write_text(content)
        reference = f"{folder}/{name}"
        return next(i for i in self.listing()["items"] if i["source"]["reference"] == reference)["source"]["url"]

    def test_links_use_the_name_logseq_uses_for_the_page(self):
        cases = (
            ("journals", "2026_11_01.md", "- a #kip\n", "Nov%201st%2C%202026"),
            ("journals", "2026_11_03.md", "- b #kip\n", "Nov%203rd%2C%202026"),
            ("journals", "2026_11_11.md", "- c #kip\n", "Nov%2011th%2C%202026"),
            ("journals", "2026_11_22.md", "- d #kip\n", "Nov%2022nd%2C%202026"),
            ("pages", "CSV-2-SQL.md", "- e #kip\n", "CSV-2-SQL"),
            ("pages", "Linux___zsh.md", "- f #kip\n", "Linux%2Fzsh"),
            ("pages", "z.md", "title:: Real Title\n\n- g #kip\n", "Real%20Title"),
            ("pages", "y.md", "- h #kip\n  title:: a block property\n", "y"),
        )
        for folder, name, content, page in cases:
            with self.subTest(name):
                self.assertEqual(self.url_for(folder, name, content), f"logseq://graph/graph?page={page}")

    def test_only_logseq_items_get_a_link(self):
        self.env["KIP_HYPRCTL"] = str(self.fake_hyprctl(json.dumps(
            [{"modmask": 64, "key": "M", "description": "Min", "mouse": False}]
        )))
        (self.base / "tips.txt").write_text("CTRL-R|history\n")
        self.assertEqual([i["source"]["url"] for i in self.listing()["items"]], ["", ""])

    def test_kind_filter(self):
        (self.graph / "journals" / "a.md").write_text("- a #kip\n- b #kip/try\n")
        self.assertEqual([i["title"] for i in self.listing("--kind", "try")["items"]], ["b"])


if __name__ == "__main__":
    unittest.main()
