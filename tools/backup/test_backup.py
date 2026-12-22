#!/usr/bin/env python3
from datetime import date, datetime
from pathlib import Path
import sys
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
        home, work = backup.profiles({}, "work", 100.0, True, True, True)
        self.assertEqual((home["active"], work["active"]), (True, False))
        self.assertEqual((home["last"], work["last"]), (None, 100.0))

    def test_nothing_reachable_is_nothing_active(self):
        self.assertFalse(any(one["active"] for one in backup.profiles({}, "", None, False, False, False)))


if __name__ == "__main__":
    unittest.main(verbosity=1)
