#!/usr/bin/env python3
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))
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
            env = {**os.environ, "HOME": home, "XDG_RUNTIME_DIR": home}

            def answer(classes):
                (Path(home) / "hypr-monitor-profile-qreep.json").write_text(json.dumps({"classes": classes}))
                done = subprocess.run([sys.executable, str(Path(__file__).with_name("resume.py"))], capture_output=True, text=True, env=env, check=True)
                return json.loads(done.stdout)

            office = answer(["work", "lid"])
            self.assertEqual((office["atWork"], [item["name"] for item in office["projects"]]), (True, ["job"]))
            house = answer(["home"])
            self.assertEqual((house["atWork"], {item["name"] for item in house["projects"]}), (False, {"job", "hobby"}))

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
