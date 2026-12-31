#!/usr/bin/env python3
"""Where was I? The projects from places.json, latest work first, as JSON.

Description: Reads git, QuestLogs, Claude session states and error reports. Writes nothing.
Usage: resume.py [--limit 3]

At work (Hyprland's monitor profile says so) only the projects of the "Work" group count.

"Latest" is your newest commit or the newest file with uncommitted changes,
whichever is later. Nobody records what you do; the files already know.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
import fnmatch
import json
import os
from pathlib import Path
import subprocess
import sys

QUESTLOGS = ("docs/ai/QUESTLOG.json", "questlog.json", "QUESTLOG.json")
SESSION_DIRS = ("~/.claude/sessions", "~/.claude-private/sessions")
# Rewritten by the wallpaper, not by you.
GENERATED = ("UnclaimedBloom*", "matugen.*")
SHOWN_FILES = 4
WORK_GROUP = "work"


def read_json(path):
    try:
        return json.loads(Path(path).read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None


def git(path, *arguments):
    # No optional locks: looking must not touch the index, or looking becomes "work".
    try:
        done = subprocess.run(["git", "--no-optional-locks", "-C", str(path), *arguments], capture_output=True, text=True, errors="replace", timeout=8)
    except (OSError, subprocess.TimeoutExpired):
        return None
    return done.stdout if done.returncode == 0 else None


def parse_status(text):
    """`git status --porcelain=v2 --branch -z` -> branch, ahead, changed paths."""
    branch, ahead, paths = "", 0, []
    entries = iter(text.split("\0"))
    for entry in entries:
        if entry.startswith("# branch.head "):
            branch = entry[14:]
        elif entry.startswith("# branch.ab "):
            ahead = int(entry.split()[2])
        elif entry.startswith("1 "):
            paths.append(entry.split(" ", 8)[8])
        elif entry.startswith("2 "):
            paths.append(entry.split(" ", 9)[9])
            next(entries, None)  # the old name
        elif entry.startswith("u "):
            paths.append(entry.split(" ", 10)[10])
        elif entry.startswith("? "):
            paths.append(entry[2:])
    return branch, ahead, paths


def current_quest(log):
    """The active quest touched last, and the step that is running or blocked, else the next one."""
    quests = [quest for quest in (log or {}).get("quests", []) if quest.get("status") == "active"]
    if not quests:
        return None
    quest = max(quests, key=lambda item: item.get("updatedAt", ""))
    for status in ("active", "blocked", "todo"):
        step = next((step for step in quest.get("steps", []) if step.get("status") == status), None)
        if step:
            return {"title": quest.get("title", ""), "step": step.get("title", ""), "status": status}
    return {"title": quest.get("title", ""), "step": "", "status": "active"}


def claude_sessions():
    found = []
    for folder in SESSION_DIRS:
        for path in Path(folder).expanduser().glob("*.json"):
            session = read_json(path)
            # A session file can outlive its session.
            if session and session.get("kind") == "interactive" and Path(f"/proc/{session.get('pid')}").exists():
                found.append({"cwd": session.get("cwd", ""), "name": session.get("name") or "", "status": session.get("status") or "", "since": session.get("statusUpdatedAt", 0) / 1000})
    return found


def describe(project, sessions):
    path = Path(project["path"]).expanduser()
    top = git(path, "rev-parse", "--show-toplevel")
    if top is None:
        return None
    root = Path(top.strip())
    branch, ahead, paths = parse_status(git(path, "status", "--porcelain=v2", "--branch", "-z", "--", ".") or "")
    changed = []
    for name in paths:
        if any(fnmatch.fnmatch(os.path.basename(name.rstrip("/")), pattern) for pattern in GENERATED):
            continue
        try:
            changed.append((os.stat(root / name).st_mtime, name))
        except OSError:
            changed.append((0, name))  # deleted: it counts, but has no time
    changed.sort(reverse=True)
    author = (git(path, "config", "user.email") or "").strip()
    # Yours only. Pulling a colleague's commit is not where you were.
    commit = (git(path, "log", "-1", "--fixed-strings", f"--author={author}", "--format=%ct%x09%s", "--", ".") or "").strip().partition("\t")
    committed = int(commit[0] or 0)
    here = [session for session in sessions if session["cwd"] == str(path) or session["cwd"].startswith(f"{path}/")]
    log = next((found for found in (read_json(path / name) for name in QUESTLOGS) if isinstance(found, dict)), None)
    return {
        "id": project.get("id") or project["name"],
        "name": project["name"],
        "at": max(committed, changed[0][0] if changed else 0),
        "branch": branch,
        "ahead": ahead,
        "changedCount": len(changed),
        "changed": [name for _, name in changed[:SHOWN_FILES]],
        "commit": commit[2],
        "committedAt": committed,
        "quest": current_quest(log),
        "sessions": sorted(here, key=lambda session: -session["since"]),
    }


def runtime_dir():
    return Path(os.environ.get("XDG_RUNTIME_DIR", "/nonexistent"))


def at_work():
    """hypr/modules/monitors.lua knows the office by its monitor and writes that down."""
    profile = read_json(runtime_dir() / "hypr-monitor-profile-qreep.json")
    return isinstance(profile, dict) and "work" in (profile.get("classes") or [])


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--limit", type=int, default=3)
    args = parser.parse_args()
    config = read_json(Path("~/.config/qreep/places.json").expanduser())
    if not config:
        print("Could not read ~/.config/qreep/places.json", file=sys.stderr)
        return 1
    working = at_work()
    projects = [project for group in config.get("groups", []) if group.get("enabled", True)
                and (not working or group.get("name", "").strip().lower() == WORK_GROUP)
                for project in group.get("projects", []) if project.get("enabled", True)]
    sessions = claude_sessions()
    with ThreadPoolExecutor(4) as pool:
        found = [item for item in pool.map(lambda project: describe(project, sessions), projects) if item and item["at"]]
    found.sort(key=lambda item: -item["at"])
    reports = (read_json(path) for path in (runtime_dir() / "qreep/attention").glob("*.json"))
    errors = [{"title": report.get("title", ""), "message": report.get("message", "")} for report in reports if report and report.get("level") == "error"]
    print(json.dumps({"atWork": working, "projects": found[:args.limit], "errors": errors}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
