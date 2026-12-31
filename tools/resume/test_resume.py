#!/usr/bin/env python3
from datetime import date, datetime
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))
import reminders
import resume


class ResumeTest(unittest.TestCase):
    def test_status(self):
        text = "\0".join(["# branch.oid abc", "# branch.head main", "# branch.ab +2 -0", "1 .M N... 100644 100644 100644 a b with space.txt",
                          "2 R. N... 100644 100644 100644 a b R100 new.txt", "old.txt", "? fresh.txt", ""])
        self.assertEqual(resume.parse_status(text), ("main", 2, ["with space.txt", "new.txt", "fresh.txt"]))

    def test_quest_prefers_the_running_step_of_the_newest_active_quest(self):
        quests = [{"title": "Old", "status": "active", "updatedAt": "2026-01-01", "steps": []},
                  {"title": "New", "status": "active", "updatedAt": "2026-02-01", "steps": [
                      {"title": "a", "status": "done"}, {"title": "b", "status": "todo"}, {"title": "c", "status": "active"}]},
                  {"title": "Finished", "status": "done", "updatedAt": "2026-03-01", "steps": []}]
        self.assertEqual(resume.current_quest({"quests": quests}), {"title": "New", "step": "c", "status": "active"})
        self.assertIsNone(resume.current_quest(None))

    def test_at_work_only_the_work_group_counts(self):
        with tempfile.TemporaryDirectory() as home:
            for name in ("job", "hobby"):
                path = Path(home) / name
                path.mkdir()
                subprocess.run(["git", "-C", str(path), "init", "-qb", "main"], check=True)
                (path / "a.txt").touch()
            config = Path(home) / ".config/qreep/places.json"
            config.parent.mkdir(parents=True)
            config.write_text(json.dumps({"groups": [{"name": group, "projects": [{"name": name, "path": f"~/{name}"}]} for group, name in (("Work", "job"), ("Personal", "hobby"))]}))
            graph = Path(home) / "graph"
            (graph / "journals").mkdir(parents=True)
            (graph / "pages").mkdir()
            (graph / "pages/Book.md").write_text("- TODO read it\n")
            (graph / "journals/2026_10_05.md").write_text("- TODO old\n")
            (graph / "journals/2026_12_31.md").write_text("- TODO bank: call them\n")
            env = {**os.environ, "HOME": home, "XDG_RUNTIME_DIR": home, "KIP_LOGSEQ_DIR": str(graph), "KIP_HYPRCTL": "true"}

            def answer(classes):
                (Path(home) / "hypr-monitor-profile-qreep.json").write_text(json.dumps({"classes": classes}))
                done = subprocess.run([sys.executable, str(Path(__file__).with_name("resume.py")), "--todos", "2"], capture_output=True, text=True, env=env, check=True)
                return json.loads(done.stdout)

            office = answer(["work", "lid"])
            self.assertEqual((office["atWork"], [item["name"] for item in office["projects"]]), (True, ["job"]))
            house = answer(["home"])
            self.assertEqual((house["atWork"], {item["name"] for item in house["projects"]}), (False, {"job", "hobby"}))
            # The newest journal first, pages last; the count includes the ones left out.
            self.assertEqual([item["title"] for item in office["todos"]], ["bank", "old"])
            self.assertEqual((office["dated"], office["todoMore"], office["todoProblem"]), ([], 1, ""))

    def todo(self, name, scheduled="", deadline="", reference="pages/a.md"):
        return {"id": name, "title": name, "text": "", "scheduled": scheduled, "deadline": deadline, "source": {"reference": reference, "url": ""}}

    def test_a_scheduled_todo_waits_for_its_day_and_then_leads(self):
        items = [self.todo("plain", reference="journals/2027_01_03.md"), self.todo("monday", "2027-01-04T09:00"), self.todo("late", "2026-12-30"),
                 self.todo("soon", deadline="2027-01-06"), self.todo("far", deadline="2027-03-01")]

        def names(day):
            return [[item["title"] for item in group] for group in resume.for_today(items, day)]

        self.assertEqual(names(date(2026, 12, 20)), [[], [], ["plain", "soon", "far"]])
        self.assertEqual(names(date(2027, 1, 2)), [["late"], ["monday", "soon"], ["plain", "far"]])
        self.assertEqual(names(date(2027, 1, 4)), [["late", "monday"], ["soon"], ["plain", "far"]])
        both = self.todo("both", "2027-01-20", "2027-01-05")
        self.assertEqual(resume.due(both, date(2027, 1, 4)), {"kind": "deadline", "time": "", "days": 1})
        started = self.todo("started", "2027-01-04", "2027-01-06")
        self.assertEqual(resume.due(started, date(2027, 1, 5)), {"kind": "scheduled", "time": "", "days": -1})
        self.assertEqual(resume.due(started, date(2027, 1, 6))["kind"], "deadline")

    def test_linked_file(self):
        links = [{"path": ""}, {"path": "/a/b.png"}, {"path": "/a/c.md"}, {"path": "/a/d.md"}]
        self.assertEqual(resume.linked_file({"links": links}), "/a/c.md")
        self.assertEqual(resume.linked_file({}), "")

    def test_each_day_is_told_once(self):
        items = [self.todo("morning", "2027-01-04"), self.todo("ten", "2027-01-04T10:00"), self.todo("ancient", "2026-10-01"), self.todo("undated")]
        fresh, told, wait = reminders.examine(items, {}, datetime(2027, 1, 4, 7, 59))
        self.assertEqual((fresh, told, wait), ([], {}, 60))
        fresh, told, wait = reminders.examine(items, told, datetime(2027, 1, 4, 8, 0))
        self.assertEqual(([item["title"] for item in fresh], fresh[0]["days"], wait), (["morning"], 0, 7200))
        # The machine slept through ten o'clock.
        fresh, told, wait = reminders.examine(items, told, datetime(2027, 1, 5, 9, 0))
        self.assertEqual(([item["title"] for item in fresh], fresh[0]["days"], wait), (["ten"], -1, None))
        self.assertEqual(reminders.examine(items, told, datetime(2027, 1, 5, 9, 1))[0], [])
        # Moved to another day: worth telling again.
        self.assertEqual(len(reminders.examine([self.todo("ten", "2027-01-05")], told, datetime(2027, 1, 5, 9, 1))[0]), 1)

    def test_latest_work_first_and_theme_files_do_not_count(self):
        with tempfile.TemporaryDirectory() as home:
            def project(name, committed):
                path = Path(home) / name
                path.mkdir()
                env = {**os.environ, "GIT_COMMITTER_DATE": f"@{committed} +0000", "GIT_AUTHOR_DATE": f"@{committed} +0000"}
                (path / "start.txt").touch()
                for command in (["init", "-qb", "main"], ["config", "user.email", "a@b.c"], ["config", "user.name", "a"], ["add", "."], ["commit", "-qm", "x"]):
                    subprocess.run(["git", "-C", str(path), *command], check=True, env=env)
                return path

            dirty = project("dirty", 1000000)
            (dirty / "work.txt").touch()
            os.utime(dirty / "work.txt", (3000000, 3000000))
            themed = project("themed", 2000000)
            (themed / "UnclaimedBloomColors.qml").touch()
            subprocess.run(["git", "-C", str(themed), "add", "."], check=True)
            config = Path(home) / ".config/qreep/places.json"
            config.parent.mkdir(parents=True)
            config.write_text(json.dumps({"groups": [{"projects": [{"id": name, "name": name, "path": f"~/{name}"} for name in ("themed", "dirty", "gone")]}]}))
            done = subprocess.run([sys.executable, str(Path(__file__).with_name("resume.py"))], capture_output=True, text=True, env={**os.environ, "HOME": home, "XDG_RUNTIME_DIR": home})
            found = json.loads(done.stdout)["projects"]
            self.assertEqual([(item["id"], item["at"], item["changedCount"]) for item in found], [("dirty", 3000000, 1), ("themed", 2000000, 0)])


if __name__ == "__main__":
    unittest.main()
