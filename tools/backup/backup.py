#!/usr/bin/env python3
"""Everything about the Borg backups that can be known without opening the repository.

Description: The facts behind qreep-backup. Prints JSON. Changes nothing.
Usage:
  backup.py overview

It reads what the backup scripts leave behind (~/.cache/qreep/borg), the journal of
borg-backup.service and borg-check.service, the timers, and the flags written in the
scripts themselves, so the card shows the rules that actually run and not a copy of
them. It never runs borg: that needs the network and the passphrase, and it would wait
on the lock while a backup runs.

A part it cannot read comes back as null with a note in "skipped", so "unknown" never
reads as "fine".
"""
from datetime import datetime, timedelta
import json
import os
from pathlib import Path
import re
import shlex
import subprocess
import sys
import time

HOME = Path.home()
CACHE = HOME / ".cache/qreep/borg"
BIN = HOME / ".local/bin"
EXCLUDES = HOME / ".config/borg/excludes.txt"
MOUNT_POINT = "/tmp/borg-last"
HISTORY_DAYS = 28
# Far enough back to find the last run to each target, not only the last four weeks.
# Warm it reads in a tenth of a second; the first read after boot can take seconds.
LOOKBACK_DAYS = 100
HISTORY_FILE = Path(os.environ.get("XDG_STATE_HOME") or HOME / ".local/state") / "borg/history.jsonl"
ARCHIVE_LINE = re.compile(r"^(Keeping|Pruning) archive.*?:\s+(\S+)\s+\w{3}, \d{4}-")
GVFS = Path(f"/run/user/{os.getuid()}/gvfs")


class Skipped(Exception):
    pass


def run(*command, timeout=5):
    try:
        done = subprocess.run(command, capture_output=True, text=True, timeout=timeout, env={**os.environ, "LC_ALL": "C.UTF-8"})
    except (OSError, subprocess.TimeoutExpired) as error:
        raise Skipped(f"{command[0]} did not answer") from error
    if done.returncode != 0:
        raise Skipped(f"{command[0]} says: {(done.stderr or done.stdout).strip().splitlines()[-1:] or ['nothing']}")
    return done.stdout


def read_json(path):
    try:
        return json.loads(Path(path).read_text(encoding="utf-8"))
    except FileNotFoundError:
        return None
    except (OSError, ValueError) as error:
        raise Skipped(f"cannot read {path}") from error


def read_text(path):
    try:
        return Path(path).read_text(encoding="utf-8")
    except OSError as error:
        raise Skipped(f"cannot read {path}") from error


def local_epoch(text):
    """Borg writes local times without a zone: 2026-12-22T08:42:48.000000."""
    try:
        return datetime.fromisoformat(str(text)).timestamp()
    except (TypeError, ValueError):
        return None


# --- the last run ------------------------------------------------------------------


def last_run(final, state, warnings):
    """final.json is the last finished archive; state.json can be newer (running, failed)."""
    last = None
    if final and final.get("archive"):
        archive = final["archive"]
        stats = archive.get("stats") or {}
        last = {
            "archive": archive.get("name", ""),
            "profile": final.get("profile", "unknown"),
            "end": local_epoch(archive.get("end")),
            "duration": archive.get("duration"),
            "files": stats.get("nfiles"),
            "size": stats.get("original_size"),
            "added": stats.get("deduplicated_size"),
            "stored": ((final.get("cache") or {}).get("stats") or {}).get("unique_csize"),
            "repo": (final.get("repository") or {}).get("location", ""),
            "warnings": 0,
        }
        if warnings and warnings.get("archive") == last["archive"]:
            last["warnings"] = len(warnings.get("messages") or [])

    now = {"state": "idle", "message": ""}
    if state:
        kind = state.get("state", "idle")
        same = last is not None and state.get("archive") == last["archive"]
        if kind == "running" and not same:
            now = {"state": "running", "message": state.get("message", ""), "profile": state.get("profile", "unknown")}
        elif kind in ("error", "failed") and not same:
            now = {"state": "failed", "message": state.get("message", ""), "profile": state.get("profile", "unknown")}
    return last, now


# --- history from the journal ------------------------------------------------------


def journal(unit, pattern, days):
    text = run("journalctl", "--user", "-u", unit, "--since", f"-{days}d", "--no-pager", "-o", "json", "--output-fields=MESSAGE", "--grep", pattern, timeout=10)
    for line in text.splitlines():
        try:
            entry = json.loads(line)
        except ValueError:
            continue
        message = entry.get("MESSAGE")
        if isinstance(message, list):
            message = bytes(message).decode("utf-8", "replace")
        yield int(entry["__REALTIME_TIMESTAMP"]) / 1_000_000, str(message or "")


def runs(entries, name):
    """Journal lines into runs: [{start, result, profile, archives}], result done|failed|skipped|running.

    profile comes from the script's "Borg target:" line (since 2026-12-22), archives from
    the prune list that follows each backup: every archive in the repository it used."""
    found = []
    for stamp, message in entries:
        if message.startswith(f"Starting {name}"):
            found.append({"start": stamp, "result": "running", "profile": "", "archives": []})
        elif not found:
            continue
        elif message.startswith("Borg target: "):
            found[-1]["profile"] = message.split(": ", 1)[1].strip()
        elif ARCHIVE_LINE.match(message):
            found[-1]["archives"].append(ARCHIVE_LINE.match(message).group(2))
        elif found[-1]["result"] not in ("running", "skipped"):
            continue
        elif message.startswith("Skipping"):
            found[-1]["result"] = "skipped"
        elif message.startswith(f"Finished {name}"):
            if found[-1]["result"] == "running":
                found[-1]["result"] = "done"
        elif message.startswith(f"Failed to start {name}"):
            found[-1]["result"] = "failed"
    # A run that never ended is still running, or the machine went down under it.
    return found


def read_history(path=HISTORY_FILE):
    """borg-to-borg-backup's one line per finished backup, by archive name."""
    found = {}
    try:
        lines = Path(path).read_text(encoding="utf-8").splitlines()
    except FileNotFoundError:
        return found
    except OSError as error:
        raise Skipped(f"cannot read {path}") from error
    for line in lines:
        try:
            entry = json.loads(line)
            found[entry["archive"]] = entry
        except (ValueError, KeyError, TypeError):
            continue
    return found


def label_targets(found, known):
    """Which repository each run went to, also for runs from before anyone wrote it down.

    Archive names are unique, so two prune lists that share a name come from the same
    repository. Runs are grouped that way, and a group takes its name from what is known:
    a "Borg target:" line, or an archive in `known` ({archive: profile}, from final.json
    and the history file). An unnamed group used in the same weeks as a named one, in
    turns with it, is the other target: there are exactly two. A group from before the
    named one (an old repository) stays "unknown", as does anything less certain."""
    parent = list(range(len(found)))

    def root(index):
        while parent[index] != index:
            parent[index] = parent[parent[index]]
            index = parent[index]
        return index

    owner = {}
    for index, one in enumerate(found):
        for archive in one["archives"]:
            if archive in owner:
                parent[root(index)] = root(owner[archive])
            else:
                owner[archive] = index

    names = {}
    spans = {}
    for index, one in enumerate(found):
        if not one["archives"]:
            continue
        group = root(index)
        first, last = spans.get(group, (one["start"], one["start"]))
        spans[group] = (min(first, one["start"]), max(last, one["start"]))
        seen = names.setdefault(group, set())
        if one["profile"] in ("home", "work"):
            seen.add(one["profile"])
        seen.update(known[archive] for archive in one["archives"] if known.get(archive) in ("home", "work"))

    named = {group: next(iter(seen)) for group, seen in names.items() if len(seen) == 1}
    kinds = set(named.values())
    if len(kinds) == 1:
        other = "work" if kinds == {"home"} else "home"
        for group, seen in names.items():
            overlaps = any(spans[group][0] < spans[peer][1] and spans[peer][0] < spans[group][1] for peer in named)
            if not seen and overlaps:
                named[group] = other

    for index, one in enumerate(found):
        if not one["profile"]:
            one["profile"] = named.get(root(index), "unknown") if one["archives"] else "unknown"
        # The archive this run made: the newest in its list.
        one["archive"] = max(one["archives"]) if one["archives"] else ""
    return found


RANK = {"done": 3, "failed": 2, "running": 1, "skipped": 0}


def days(backups, today, history=None, count=HISTORY_DAYS):
    """One entry per day, oldest first: the best thing that happened that day, or none,
    where it went, and what it added (known only from the history file)."""
    history = history or {}
    best = {}
    for one in backups:
        day = datetime.fromtimestamp(one["start"]).date().isoformat()
        if day not in best or RANK[one["result"]] > RANK[best[day]["result"]]:
            best[day] = one
    found = []
    for back in range(count - 1, -1, -1):
        day = (today - timedelta(days=back)).isoformat()
        one = best.get(day)
        added = [entry["added"] for entry in history.values() if str(entry.get("end", "")).startswith(day) and isinstance(entry.get("added"), (int, float))]
        found.append({
            "day": day,
            "result": one["result"] if one else "none",
            "profile": one.get("profile", "unknown") if one else "",
            "added": sum(added) if added else None,
        })
    return found


def last_per_target(backups, known_ends):
    """{profile: epoch} of the newest finished backup to each target."""
    found = dict(known_ends)
    for one in backups:
        if one["result"] == "done" and one.get("profile") in ("home", "work"):
            found[one["profile"]] = max(found.get(one["profile"]) or 0, one["start"])
    return found


# --- where it goes -----------------------------------------------------------------


def assignments(text):
    """NAME="value" lines of a shell file. Only plain ones; anything clever is ignored."""
    return dict(re.findall(r'^\s*([A-Z_]+)="([^"$]*)"\s*$', text, re.M))


def profiles(env, lasts, home_here, work_mounted, work_known):
    home = {
        "id": "home",
        "name": "Home NAS",
        "where": env.get("HOME_BORG_REPO", "").replace("ssh://", ""),
        "reachable": home_here,
        "how": "on the home network" if home_here else "not on the home network",
    }
    work = {
        "id": "work",
        "name": "Atlas share",
        "where": "/".join(part for part in (env.get("WORK_SMB_SERVER", ""), env.get("WORK_SMB_SHARE", ""), env.get("WORK_BORG_SUBDIR", "")) if part),
        "reachable": work_mounted or work_known,
        "how": "share mounted" if work_mounted else "on the Uni.lu network" if work_known else "not on the Uni.lu network",
    }
    # borg-env picks home first when both answer.
    active = "home" if home_here else "work" if work["reachable"] else ""
    for one in (home, work):
        one["active"] = one["id"] == active
        one["last"] = lasts.get(one["id"])
    return [home, work]


def home_reachable(env):
    prefix, nas = env.get("HOME_NET_PREFIX"), env.get("HOME_NAS_IP")
    if not prefix or not nas:
        return False
    try:
        if prefix not in run("ip", "-4", "addr", "show"):
            return False
        run("ping", "-c", "1", "-W", "1", nas)
        return True
    except Skipped:
        return False


def work_reachable(env):
    server = env.get("WORK_SMB_SERVER", "")
    mounted = bool(server) and GVFS.is_dir() and any(path.name.lower().startswith(f"smb-share:server={server},share=".lower()) for path in GVFS.iterdir())
    if mounted:
        return True, True
    try:
        run("getent", "hosts", server, timeout=2)
        return False, True
    except Skipped:
        return False, False


# --- the rules ---------------------------------------------------------------------


def create_flags(script):
    """The `borg ... create` command of the backup script: compression, sources."""
    match = re.search(r"\bcreate \\\n(.*?)(?:\n\s*\n|\n[^\n]*\brc=)", script, re.S)
    if not match:
        raise Skipped("no borg create command in the backup script")
    words = shlex.split(match.group(1).replace("\\\n", " "), comments=False)
    compression = next((words[i + 1] for i, word in enumerate(words[:-1]) if word == "--compression"), "")
    archive = next((i for i, word in enumerate(words) if "::" in word), None)
    sources = []
    if archive is not None:
        for word in words[archive + 1:]:
            if word.startswith(">") or word.startswith("2>"):
                break
            sources.append(word)
    return {"compression": compression, "sources": sources, "oneFileSystem": "--one-file-system" in words}


def keep(script):
    return [[name, int(count)] for name, count in re.findall(r"--keep-(\w+)\s+(\d+)", script)]


def exclude_count(text):
    return sum(1 for line in text.splitlines() if line.strip() and not line.lstrip().startswith("#"))


def timer(name):
    text = run("systemctl", "--user", "show", name, "--timestamp=unix", "-p", "NextElapseUSecRealtime", "-p", "LastTriggerUSec")
    values = dict(line.split("=", 1) for line in text.splitlines() if "=" in line)

    def stamp(value):
        return float(value[1:]) if value.startswith("@") else None

    return {"next": stamp(values.get("NextElapseUSecRealtime", "")), "last": stamp(values.get("LastTriggerUSec", ""))}


def active(unit):
    try:
        return run("systemctl", "--user", "is-active", unit).strip() == "active"
    except Skipped:
        return False


def mounted(point=MOUNT_POINT):
    try:
        return any(line.split()[1] == point for line in Path("/proc/self/mounts").read_text().splitlines())
    except OSError:
        return False


# --- all of it ---------------------------------------------------------------------


def overview():
    skipped = []

    def attempt(what, work, fallback=None):
        try:
            return work()
        except Skipped as error:
            skipped.append({"part": what, "reason": str(error)})
            return fallback

    final = attempt("last backup", lambda: read_json(CACHE / "final.json"))
    state = attempt("backup state", lambda: read_json(CACHE / "state.json"))
    warnings = attempt("warnings", lambda: read_json(CACHE / "warnings.json"))
    last, now = last_run(final, state, warnings)

    history = attempt("size history", read_history, {})
    known = {name: entry.get("profile", "") for name, entry in history.items()}
    known_ends = {}
    for entry in history.values():
        end = local_epoch(entry.get("end"))
        if entry.get("profile") in ("home", "work") and end:
            known_ends[entry["profile"]] = max(known_ends.get(entry["profile"], 0), end)
    if last and last["profile"] in ("home", "work"):
        known[last["archive"]] = last["profile"]
        if last["end"]:
            known_ends[last["profile"]] = max(known_ends.get(last["profile"], 0), last["end"])
    backups = attempt("backup history", lambda: label_targets(runs(journal("borg-backup.service", "Borg backup|Skipping Borg backup|Borg target: |Keeping archive|Pruning archive", LOOKBACK_DAYS), "Borg backup"), known), [])
    checks = attempt("check history", lambda: runs(journal("borg-check.service", "Borg repository check|Skipping Borg check", 60), "Borg repository check"), [])
    finished_checks = [one for one in checks if one["result"] == "done"]

    env = attempt("targets", lambda: assignments(read_text(BIN / "borg-env")), {})
    work_mounted, work_known = work_reachable(env) if env else (False, False)

    rules = {
        "create": attempt("what is backed up", lambda: create_flags(read_text(BIN / "borg-to-borg-backup"))),
        "keep": attempt("retention", lambda: keep(read_text(BIN / "borg-prune")), []),
        "excludes": {"path": str(EXCLUDES).replace(str(HOME), "~"), "count": attempt("excludes", lambda: exclude_count(read_text(EXCLUDES)))},
    }

    return {
        "now": time.time(),
        "last": last,
        "running": now,
        "history": days(backups, datetime.now().date(), history),
        "profiles": profiles(env, last_per_target(backups, known_ends), home_reachable(env), work_mounted, work_known),
        "schedule": {
            "backup": attempt("backup timer", lambda: timer("borg-backup.timer")),
            "check": attempt("check timer", lambda: timer("borg-check.timer")),
            "lastCheck": finished_checks[-1]["start"] if finished_checks else None,
            # A newer start with no end: the machine went down under it, or it runs now.
            "lastCheckStarted": checks[-1]["start"] if checks else None,
            "checkRunning": active("borg-check.service"),
            "backupRunning": active("borg-backup.service"),
        },
        "rules": rules,
        "mount": {"path": MOUNT_POINT, "mounted": mounted()},
        "skipped": skipped,
    }


def main():
    if sys.argv[1:] != ["overview"]:
        print(__doc__, file=sys.stderr)
        return 2
    print(json.dumps(overview()))
    return 0


if __name__ == "__main__":
    sys.exit(main())
