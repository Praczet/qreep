#!/usr/bin/env python3
from datetime import date, datetime
from pathlib import Path
import sys
import tempfile
import unittest

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))
import backup


def at(text):
    return datetime.fromisoformat(text).timestamp()


CREATE = '''borg_run --log-json --lock-wait 3600 create \\
  --json \\
  --compression zstd,6 \\
  --one-file-system \\
  --exclude-from "$HOME/.config/borg/excludes.txt" \\
  "$BORG_REPO::$archive" \\
  /home/adam \\
  /srv/http \\
  >"$run_final_file" \\
  2> >(tee "$error_log" >"$progress_pipe")

rc=$?
'''


class RunsTest(unittest.TestCase):
    def test_reads_done_skipped_failed_and_unfinished(self):
        found = backup.runs([
            (at("2026-12-01T08:00"), "Starting Borg backup..."),
            (at("2026-12-01T08:05"), "Finished Borg backup."),
            (at("2026-12-02T08:00"), "Starting Borg backup..."),
            (at("2026-12-02T08:00"), "Skipping Borg backup: no Borg target is reachable."),
            (at("2026-12-02T08:00"), "Finished Borg backup."),
            (at("2026-12-03T08:00"), "Starting Borg backup..."),
            (at("2026-12-03T08:01"), "Failed to start Borg backup."),
            (at("2026-12-04T08:00"), "Starting Borg backup..."),
        ], "Borg backup")
        self.assertEqual([one["result"] for one in found], ["done", "skipped", "failed", "running"])

    def test_a_day_keeps_its_best_run(self):
        found = [{"start": at("2026-12-03T08:00"), "result": "failed"}, {"start": at("2026-12-03T12:00"), "result": "done"}]
        history = backup.days(found, date(2026, 12, 4), count=3)
        self.assertEqual([one["result"] for one in history], ["none", "done", "none"])
        self.assertEqual(history[-1]["day"], "2026-12-04")


def keeping(name):
    return f"Keeping archive (rule: daily #1):            {name}          Tue, 2026-12-22 08:39:10 [0053ef]"


def run(start, archives, profile=""):
    return {"start": at(start), "result": "done", "profile": profile, "archives": archives}


class TargetsTest(unittest.TestCase):
    def test_reads_target_line_and_prune_list(self):
        found = backup.runs([
            (at("2026-12-22T08:00"), "Starting Borg backup..."),
            (at("2026-12-22T08:00"), "Borg target: work"),
            (at("2026-12-22T08:04"), keeping("arch-adam-2026-12-22-080000")),
            (at("2026-12-22T08:04"), "Pruning archive (1/1):                       arch-adam-2026-11-13-075303          Fri, 2026-11-13 07:53:04 [80caa8]"),
            (at("2026-12-22T08:05"), "Finished Borg backup."),
        ], "Borg backup")
        self.assertEqual((found[0]["profile"], found[0]["archives"], found[0]["result"]), ("work", ["arch-adam-2026-12-22-080000", "arch-adam-2026-11-13-075303"], "done"))

    def test_turns_in_the_same_weeks_name_the_other_target(self):
        found = backup.label_targets([
            run("2026-12-01T08:00", ["w1"]),
            run("2026-12-05T10:00", ["h1"]),
            run("2026-12-08T08:00", ["w1", "w2"]),
            run("2026-12-13T12:00", ["h1", "h2"]),
            run("2026-12-15T08:00", ["w2", "w3"]),
        ], {"w3": "work"})
        self.assertEqual([one["profile"] for one in found], ["work", "home", "work", "home", "work"])
        self.assertEqual(found[3]["archive"], "h2")

    def test_an_old_repository_stays_unknown(self):
        found = backup.label_targets([
            run("2026-06-01T08:00", ["old1"]),
            run("2026-06-08T08:00", ["old1", "old2"]),
            run("2026-12-01T08:00", ["w1"]),
            run("2026-12-08T08:00", ["w1", "w2"]),
        ], {"w2": "work"})
        self.assertEqual([one["profile"] for one in found], ["unknown", "unknown", "work", "work"])

    def test_a_written_target_wins_and_nothing_known_names_nothing(self):
        self.assertEqual(backup.label_targets([run("2026-12-01T08:00", ["a"], "home")], {})[0]["profile"], "home")
        self.assertEqual(backup.label_targets([run("2026-12-01T08:00", ["a"]), run("2026-12-02T08:00", ["b"])], {})[0]["profile"], "unknown")

    def test_last_per_target(self):
        lasts = backup.last_per_target([run("2026-12-19T17:00", ["h"], "home"), run("2026-12-22T08:00", ["w"], "work")], {"work": at("2026-12-22T08:42")})
        self.assertEqual(lasts, {"home": at("2026-12-19T17:00"), "work": at("2026-12-22T08:42")})


class HistoryTest(unittest.TestCase):
    def test_reads_lines_and_skips_broken_ones(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "history.jsonl"
            path.write_text('{"archive": "a", "profile": "home", "end": "2026-12-03T08:00:00", "added": 5}\nnot json\n{"no": "archive"}\n')
            self.assertEqual(list(backup.read_history(path)), ["a"])
            self.assertEqual(backup.read_history(Path(folder) / "missing.jsonl"), {})

    def test_a_day_carries_its_target_and_size(self):
        history = {"a": {"archive": "a", "end": "2026-12-03T08:00:00", "added": 5}}
        found = backup.days([run("2026-12-03T07:55", ["a"], "home")], date(2026, 12, 4), history, count=2)
        self.assertEqual(found[0], {"day": "2026-12-03", "result": "done", "profile": "home", "added": 5})
        self.assertEqual(found[1]["added"], None)


class LastRunTest(unittest.TestCase):
    FINAL = {"archive": {"name": "a1", "end": "2026-12-22T08:42:48.000000", "stats": {"nfiles": 3}}, "profile": "work"}

    def test_warnings_count_only_for_the_same_archive(self):
        last, _ = backup.last_run(self.FINAL, None, {"archive": "a1", "messages": ["x", "y"]})
        self.assertEqual((last["warnings"], last["files"], last["profile"]), (2, 3, "work"))
        self.assertEqual(backup.last_run(self.FINAL, None, {"archive": "a0", "messages": ["x"]})[0]["warnings"], 0)

    def test_a_late_running_line_for_a_finished_archive_is_not_running(self):
        self.assertEqual(backup.last_run(self.FINAL, {"state": "running", "archive": "a1"}, None)[1]["state"], "idle")
        self.assertEqual(backup.last_run(self.FINAL, {"state": "running", "archive": "a2"}, None)[1]["state"], "running")
        self.assertEqual(backup.last_run(self.FINAL, {"state": "error", "archive": "a2"}, None)[1]["state"], "failed")


class RulesTest(unittest.TestCase):
    def test_reads_the_create_command(self):
        self.assertEqual(backup.create_flags(CREATE), {"compression": "zstd,6", "sources": ["/home/adam", "/srv/http"], "oneFileSystem": True})

    def test_no_create_command_is_skipped_not_empty(self):
        with self.assertRaises(backup.Skipped):
            backup.create_flags("echo hello\n")

    def test_retention_and_excludes(self):
        self.assertEqual(backup.keep("borg_run prune \\\n  --keep-daily 7 \\\n  --keep-weekly 4 \\\n"), [["daily", 7], ["weekly", 4]])
        self.assertEqual(backup.exclude_count("# comment\n\n*/tmp\n  # indented\n*.log\n"), 2)

    def test_only_plain_assignments(self):
        env = backup.assignments('HOME_NAS_IP="192.168.0.100"\nWORK_GVFS_ROOT="/run/user/$(id -u)/gvfs"\nexport X=1\n')
        self.assertEqual(env, {"HOME_NAS_IP": "192.168.0.100"})


class ProfilesTest(unittest.TestCase):
    def test_home_wins_when_both_answer_and_last_goes_to_its_profile(self):
        home, work = backup.profiles({}, {"work": 100.0}, True, True, True)
        self.assertEqual((home["active"], work["active"]), (True, False))
        self.assertEqual((home["last"], work["last"]), (None, 100.0))

    def test_nothing_reachable_is_nothing_active(self):
        self.assertFalse(any(one["active"] for one in backup.profiles({}, {}, False, False, False)))


if __name__ == "__main__":
    unittest.main(verbosity=1)
