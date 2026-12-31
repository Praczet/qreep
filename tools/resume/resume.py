#!/usr/bin/env python3
"""Where was I? The projects from places.json, latest work first, and open todos, as JSON.

Description: Reads git, QuestLogs, Claude session states, error reports and kip's todos. Writes nothing.
Usage: resume.py [--limit 3] [--todos 5]

At work (Hyprland's monitor profile says so) only the projects of the "Work" group count.

"Latest" is your newest commit or the newest file with uncommitted changes,
whichever is later. Nobody records what you do; the files already know.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
from datetime import date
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
# Todos with a day show themselves this many days early, and this many fit on the line.
COMING_DAYS = 7
LINE_NOTES = 4
WORK_GROUP = "work"
# This repository's kip, not the installed copy, which may be older than this file.
KIP = Path(__file__).resolve().parent.parent / "kip/kip"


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


def linked_file(item):
    """The first Markdown file kip found in a todo, or ""."""
    return next((link["path"] for link in item.get("links", []) if link["path"].lower().endswith(".md")), "")


def due(item, today):
    """The date that matters now: {"kind", "time", "days"} with days from today, or None without one.
    A day that has come wins over one that has not, and a deadline over a start."""
    dates = [{"kind": kind, "time": item[kind][11:], "days": (date.fromisoformat(item[kind][:10]) - today).days}
             for kind in ("deadline", "scheduled") if item.get(kind)]
    return next((when for when in dates if when["days"] <= 0), min(dates, key=lambda when: when["days"], default=None))


def for_today(items, today):
    """-> todos whose day is today or gone, those of the coming week, and the rest.
    The first two by day; the rest by journal, newest first, then pages. A todo that
    starts later than the coming week is in none of them."""
    now, coming, rest = [], [], []
    for item in items:
        when = due(item, today)
        found = {"title": item["title"], "text": item["text"], "reference": item["source"]["reference"], "url": item["source"]["url"],
                 "path": linked_file(item), **(when or {})}
        if when and when["days"] <= COMING_DAYS:
            (now if when["days"] <= 0 else coming).append(found)
        elif not item.get("scheduled"):
            rest.append(found)
    for dated in (now, coming):
        dated.sort(key=lambda item: (item["days"], item["time"]))
    rest.sort(key=lambda item: item["reference"] if item["reference"].startswith("journals/") else "", reverse=True)
    return now, coming, rest


def read_todos():
    """-> kip's open todos, and what went wrong."""
    try:
        done = subprocess.run([sys.executable, str(KIP), "list", "todo", "--json"], capture_output=True, text=True, stdin=subprocess.DEVNULL, timeout=8)
        document = json.loads(done.stdout)
    except (OSError, ValueError, subprocess.TimeoutExpired):
        return [], "No todos: `kip list todo --json` failed. Run it in a terminal to see why."
    for source in document["sources"]:
        if source["id"] == "logseq" and source["status"] == "error":
            return [], f"No todos from {source['path']}: {source['error']}"
    return document["items"], ""


def open_todos(limit):
    """-> the todos with a day, the ones without, how many are left out, and what went wrong."""
    items, problem = read_todos()
    now, coming, rest = for_today(items, date.today())
    # When the line is full, today comes before the oldest debts, and both before next week.
    dated = (now[-LINE_NOTES:] + coming)[:LINE_NOTES]
    return dated, rest[:limit], len(now) + len(coming) - len(dated) + max(0, len(rest) - limit), problem


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--limit", type=int, default=3)
    parser.add_argument("--todos", type=int, default=5)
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
    with ThreadPoolExecutor(5) as pool:
        todo = pool.submit(open_todos, args.todos)
        found = [item for item in pool.map(lambda project: describe(project, sessions), projects) if item and item["at"]]
    dated, todos, todo_more, todo_problem = todo.result()
    found.sort(key=lambda item: -item["at"])
    reports = (read_json(path) for path in (runtime_dir() / "qreep/attention").glob("*.json"))
    errors = [{"title": report.get("title", ""), "message": report.get("message", "")} for report in reports if report and report.get("level") == "error"]
    print(json.dumps({"atWork": working, "projects": found[:args.limit], "errors": errors,
                      "dated": dated, "todos": todos, "todoMore": todo_more, "todoProblem": todo_problem}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
