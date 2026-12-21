#!/usr/bin/env python3
from datetime import datetime
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest import mock

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))
import doctor

NOW = 1_800_000_000


def always(level="warning", settle=0):
    return {"x": lambda now, known: iter([doctor.problem("x", level, "t", "d", settle=settle)])}


def skips(now, known):
    raise doctor.Skipped("no permission")


class NotesTest(unittest.TestCase):
    def test_told_once_and_again_when_worse(self):
        state, answer = doctor.examine({}, NOW, always())
        self.assertTrue(answer["problems"][0]["fresh"])
        state, answer = doctor.examine(state, NOW + 60, always())
        self.assertEqual((answer["problems"][0]["fresh"], answer["problems"][0]["since"]), (False, NOW))
        state, answer = doctor.examine(state, NOW + 120, always("urgent"))
        self.assertTrue(answer["problems"][0]["fresh"])
        state, answer = doctor.examine(state, NOW + 180, always("warning"))
        self.assertFalse(answer["problems"][0]["fresh"])

    def test_fixed_then_back_is_news(self):
        state, _ = doctor.examine({}, NOW, always())
        state, answer = doctor.examine(state, NOW + 60, {})
        self.assertEqual((state["known"], answer["problems"]), ({}, []))
        self.assertTrue(doctor.examine(state, NOW + 120, always())[1]["problems"][0]["fresh"])

    def test_settling_problems_wait_before_they_show(self):
        state, answer = doctor.examine({}, NOW, always(settle=3600))
        self.assertEqual(answer["problems"], [])
        self.assertTrue(doctor.examine(state, NOW + 3600, always(settle=3600))[1]["problems"][0]["fresh"])

    def test_later_hides_until_its_time(self):
        state, _ = doctor.examine({}, NOW, always())
        state["later"] = {"x": NOW + 100, "gone": NOW + 100}
        state, answer = doctor.examine(state, NOW + 50, always())
        self.assertEqual((answer["problems"], answer["putOff"], list(state["later"])), ([], 1, ["x"]))
        self.assertEqual(len(doctor.examine(state, NOW + 101, always())[1]["problems"]), 1)

    def test_a_check_that_cannot_look_keeps_what_it_knew(self):
        state, _ = doctor.examine({}, NOW, always())
        state, answer = doctor.examine(state, NOW + 60, {"x": skips})
        self.assertEqual(([item["id"] for item in answer["problems"]], answer["skipped"][0]["reason"]), (["x"], "no permission"))
        broken = {"bad": lambda now, known: 1 / 0, **always()}
        self.assertEqual(len(doctor.examine({}, NOW, broken)[1]["problems"]), 1)

    def test_urgent_first(self):
        checks = {"a": lambda now, known: iter([doctor.problem("w", "warning", "", ""), doctor.problem("u", "urgent", "", "")])}
        self.assertEqual([item["id"] for item in doctor.examine({}, NOW, checks)[1]["problems"]], ["u", "w"])


class ChecksTest(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.base = Path(temporary.name)
        for name in ("BORG", "DUMPS", "RECOVERY"):
            patch = mock.patch.object(doctor, name, self.base / name)
            patch.start()
            self.addCleanup(patch.stop)
        doctor.BORG.mkdir()
        doctor.DUMPS.mkdir()

    def borg(self, days_old, state="success", rc=0, messages=None):
        end = datetime.fromtimestamp(NOW - days_old * doctor.DAY).isoformat()
        (doctor.BORG / "final.json").write_text(json.dumps({"archive": {"end": end}}))
        (doctor.BORG / "state.json").write_text(json.dumps({"state": state, "rc": rc, "archive": "a", "message": "busy"}))
        if messages is not None:
            (doctor.BORG / "warnings.json").write_text(json.dumps({"archive": "a", "messages": messages}))
        return [(item["id"], item["level"]) for item in doctor.check_borg(NOW, {})]

    def test_borg(self):
        self.assertEqual(self.borg(1), [])
        self.assertEqual(self.borg(4), [("borg:old", "warning")])
        self.assertEqual(self.borg(8), [("borg:old", "urgent")])
        self.assertEqual(self.borg(1, "error"), [("borg:failed", "warning")])
        with self.assertRaisesRegex(doctor.Skipped, "weren't saved"):
            self.borg(1, rc=1)
        with self.assertRaisesRegex(doctor.Skipped, "weren't saved"):
            (doctor.BORG / "warnings.json").write_text('{"archive": "older", "messages": []}')
            self.borg(1, rc=1)
        self.assertEqual(self.borg(1, rc=1, messages=["/a: file changed while we backed it up"]), [])
        self.assertEqual(self.borg(1, rc=1, messages=["/a: Permission denied"]), [("borg:warnings", "warning")])

    def test_dumps(self):
        doctor.RECOVERY.write_text(json.dumps({"mariadb": {"requiredDumps": ["eos"], "optionalDumps": ["eos_x"]}}))
        dump = doctor.DUMPS / "eos-2026-12-21-132921.sql.zst"
        dump.touch()
        now = dump.stat().st_mtime
        [item] = doctor.check_dumps(now, {})
        self.assertIn("eos_x (never)", item["detail"])
        self.assertNotIn("eos (", item["detail"])
        self.assertIn("eos (3 days)", list(doctor.check_dumps(now + 3 * doctor.DAY, {}))[0]["detail"])

    def test_disk_levels(self):
        self.assertEqual([doctor.disk_level(*pair) for pair in ((40, ""), (4.9, ""), (1.6, ""), (5.2, "warning"), (2.3, "urgent"), (6, "urgent"))],
                         ["", "warning", "urgent", "warning", "urgent", ""])

    def test_services_and_snapshots(self):
        with mock.patch.object(doctor, "run", return_value="cups.service loaded failed failed CUPS\napp-zen@1.service loaded failed failed Zen\n"):
            self.assertEqual([item["id"] for item in doctor.check_services(NOW, {})], ["unit:system:cups.service", "unit:user:cups.service"])
        listed = lambda *command: json.dumps({command[3]: [{"number": 0, "date": ""}, {"number": 7, "date": datetime.fromtimestamp(NOW - 72 * doctor.DAY).isoformat(" ")}]})
        with mock.patch.object(doctor, "run", side_effect=listed):
            items = list(doctor.check_snapshots(NOW, {}))
        self.assertEqual(items[0]["title"], "1 old snapshot of /")
        self.assertIn("72 days", items[0]["detail"])


if __name__ == "__main__":
    unittest.main()
