#!/usr/bin/env python3
"""Look for trouble that nobody else reports. Changes nothing but its own notes.

Description: The checks behind qreep-doctor. Prints JSON.
Usage:
  doctor.py check             run every check
  doctor.py later ID 1d|1w    say nothing about this problem for a while

A new check is a function that yields problem(...). Add it to CHECKS. If it cannot
tell, it raises Skipped, so "could not look" never reads as "all well".

Notes (since when, and what you put off): ~/.local/state/qreep/doctor.json
"""
import argparse
from datetime import datetime
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time

HOUR, DAY = 3600, 86400
STATE = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state") / "qreep/doctor.json"
BORG = Path.home() / ".cache/qreep/borg"
DUMPS = Path.home() / "Data/mariadb-dumps"
RECOVERY = Path.home() / "arch-recovery/config/recovery.json"
LATER = {"1d": DAY, "1w": 7 * DAY}


class Skipped(Exception):
    pass


def problem(id, level, title, detail, command="", settle=0):
    """level: urgent or warning. settle: seconds it must last before you hear of it, for
    things that repair themselves shortly after the laptop wakes up."""
    return {"id": id, "level": level, "title": title, "detail": detail, "command": command, "settle": settle}


def run(*command):
    try:
        done = subprocess.run(command, capture_output=True, text=True, timeout=5, env={**os.environ, "LC_ALL": "C.UTF-8"})
    except (OSError, subprocess.TimeoutExpired) as error:
        raise Skipped(f"not checked, {command[0]} did not answer") from error
    if done.returncode != 0:
        reason = (done.stderr or done.stdout).strip().split("\n")[-1] or "failed without a reason"
        raise Skipped(f"not checked, {command[0]} says: {reason}")
    return done.stdout


def read_json(path):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        raise Skipped(f"not checked, cannot read {path}") from error


def days(seconds):
    count = int(seconds // DAY)
    return f"{count} day" + ("" if count == 1 else "s")


def disk_level(percent, previous):
    """Half a percent of slack on the way out, so a disk on the line does not flicker."""
    if percent < 2 + (0.5 if previous == "urgent" else 0):
        return "urgent"
    if percent < 5 + (0.5 if previous else 0):
        return "warning"
    return ""


def check_disk(now, known):
    disk = os.statvfs("/")
    free, used = disk.f_bavail * disk.f_frsize, (disk.f_blocks - disk.f_bfree) * disk.f_frsize
    level = disk_level(free / (free + used) * 100, known.get("disk", {}).get("level", ""))
    if level:
        yield problem("disk", level, f"Disk: {free / 1024**3:.1f} GB left", "At zero, saving files, updates and databases start to fail. See what takes the space, and remember old snapshots.", "gdu ~")


def check_services(now, known):
    for scope, option in (("system", []), ("user", ["--user"])):
        for line in run("systemctl", *option, "list-units", "--state=failed", "--no-legend", "--plain").splitlines():
            unit = line.split()[0] if line.split() else ""
            # An app you started from a launcher and that crashed is not a service.
            if unit and not unit.startswith("app-"):
                flag = "--user " if option else ""
                yield problem(f"unit:{scope}:{unit}", "warning", f"{unit} failed", f"This {scope} service stopped with an error and does not run now. The log says why.", f"journalctl {flag}-u {unit} -n 50")


def check_borg(now, known):
    final = read_json(BORG / "final.json")
    state = read_json(BORG / "state.json")
    try:
        # Borg writes local time without a zone.
        age = now - datetime.fromisoformat(final["archive"]["end"]).timestamp()
    except (KeyError, TypeError, ValueError) as error:
        raise Skipped("not checked, no finished backup on record") from error
    if age > 3 * DAY:
        yield problem("borg:old", "urgent" if age > 7 * DAY else "warning", f"No backup for {days(age)}", "Everything since then exists only on this laptop. It needs the home NAS or the work share within reach.", "borg-backup", settle=HOUR)
    if state.get("state") == "error":
        yield problem("borg:failed", "warning", "The last backup failed", str(state.get("message") or "Borg gave no reason."), "journalctl --user -u borg-backup -n 50")
    elif state.get("state") == "success" and state.get("rc") == 1:
        try:
            warnings = read_json(BORG / "warnings.json")
        except Skipped:
            warnings = {}
        if warnings.get("archive") != state.get("archive"):
            raise Skipped("the last backup had warnings, but they weren't saved. The next backup will save them.")
        # Files in use change under Borg every day. That one is weather, not trouble.
        messages = [text for text in warnings.get("messages", []) if "file changed while we backed it up" not in text]
        if messages:
            yield problem("borg:warnings", "warning", f"The last backup skipped something ({len(messages)})", messages[0][:200], f"jq -r '.messages[]' {BORG}/warnings.json")


def check_dumps(now, known):
    lists = read_json(RECOVERY).get("mariadb", {})
    old = []
    for name in lists.get("requiredDumps", []) + lists.get("optionalDumps", []):
        times = [path.stat().st_mtime for path in DUMPS.glob(f"{name}-????-??-??-??????.sql.zst")]
        if not times or now - max(times) > 2 * DAY:
            old.append(name + (f" ({days(now - max(times))})" if times else " (never)"))
    if old:
        yield problem("dumps", "warning", "Database dumps are too old", "Borg would restore old data for: " + ", ".join(old) + ".", "~/Development/scripts/bin/mariadb-nightly-dump", settle=HOUR)


def check_snapshots(now, known):
    for config in ("root", "home"):
        listed = json.loads(run("snapper", "--jsonout", "-c", config, "list", "--columns", "number,date"))
        old = [item for item in listed.get(config, []) if item["number"] and item["date"] and now - datetime.fromisoformat(item["date"]).timestamp() > 30 * DAY]
        if old:
            oldest = now - min(datetime.fromisoformat(item["date"]).timestamp() for item in old)
            yield problem(f"snapshots:{config}", "warning", f"{len(old)} old snapshot{'' if len(old) == 1 else 's'} of {'/' if config == 'root' else '/home'}", f"The oldest is {days(oldest)} old. It keeps every file deleted since then, so the disk fills up unseen.", f"sudo snapper -c {config} list")


CHECKS = {"disk": check_disk, "services": check_services, "borg": check_borg, "dumps": check_dumps, "snapshots": check_snapshots}


def examine(state, now, checks=CHECKS):
    """Runs the checks and updates the notes. Returns what to show."""
    known, later = state.get("known", {}), state.get("later", {})
    found, skipped, kept = [], [], set()
    for name, check in checks.items():
        try:
            for item in check(now, known):
                found.append({**item, "check": name})
        except Skipped as reason:
            skipped.append({"check": name, "reason": str(reason)})
            # Could not look. Whatever was wrong before is not known to be fixed.
            kept.add(name)
        except Exception as error:  # one broken check must not silence the others
            skipped.append({"check": name, "reason": f"not checked, {type(error).__name__}: {error}"})
            kept.add(name)
    ids = {item["id"] for item in found}
    found += [note["item"] for id, note in known.items() if id not in ids and note["item"]["check"] in kept]

    notes, shown = {}, []
    for item in found:
        before = known.get(item["id"])
        since = before["since"] if before else now
        told = before["told"] if before else ""
        late = later.get(item["id"], 0) > now
        ready = now - since >= item["settle"]
        # Heard once, and again only if it got worse.
        fresh = ready and not late and (told == "" or (told == "warning" and item["level"] == "urgent"))
        notes[item["id"]] = {"since": since, "level": item["level"], "told": item["level"] if fresh else told, "item": item}
        if ready and not late:
            shown.append({**{key: item[key] for key in ("id", "level", "title", "detail", "command")}, "since": since, "fresh": fresh})
    shown.sort(key=lambda item: (item["level"] != "urgent", item["since"]))
    put_off = {id: until for id, until in later.items() if id in notes and until > now}
    return {"known": notes, "later": put_off}, {"checkedAt": now, "problems": shown, "putOff": len(put_off), "skipped": skipped}


def write_state(state):
    STATE.parent.mkdir(parents=True, exist_ok=True)
    handle, temporary = tempfile.mkstemp(dir=STATE.parent, prefix=".doctor")
    with os.fdopen(handle, "w", encoding="utf-8") as file:
        json.dump(state, file, indent=2)
    os.replace(temporary, STATE)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    actions = parser.add_subparsers(dest="action", required=True)
    actions.add_parser("check")
    later = actions.add_parser("later")
    later.add_argument("id")
    later.add_argument("time", choices=LATER)
    args = parser.parse_args()
    try:
        state = read_json(STATE)
    except Skipped:
        state = {}
    now = time.time()
    if args.action == "later":
        if args.id not in state.get("known", {}):
            print(f"no such problem: {args.id}", file=sys.stderr)
            return 1
        state.setdefault("later", {})[args.id] = now + LATER[args.time]
    state, answer = examine(state, now)
    write_state(state)
    print(json.dumps(answer))
    return 0


if __name__ == "__main__":
    sys.exit(main())
